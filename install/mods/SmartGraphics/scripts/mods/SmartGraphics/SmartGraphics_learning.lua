-- SmartGraphics v4.7.10.35: bounded cross-map model, balanced strata, A/B-safe rollover.
-- This is a library of the EXISTING SmartGraphics, not a second game mod.
-- Pure Lua 5.1/LuaJIT; the host passes its DMF-sanctioned file API explicitly.
-- Never changes native rendering, input, textures, or graphics settings.
return function(api)
    local M = {}
    local fmt,abs,sqrt,max,min,floor = string.format,math.abs,math.sqrt,math.max,math.min,math.floor
    local io_api,path = api.io,api.path
    local models={cal={},cost={},pair={},profile={},texture={},bridge={},recent={},short={},scene={},global={},benchmark={}}
    local mission_token_context={}
    local mission_window_signatures={}
    local mission_profiles={} -- transient token map; never written in checkpoint
    local profile_catalog={} -- at most 128 short IDs per current journal epoch
    local catalog_count=0
    local generation,offset,loaded,snapshot_slot,dirty=0,0,false,nil,0
    local migration,original_file_size=nil,0
    local restore_job=nil
    local imported,invalid_lines=0,0
    local model_error=nil
    local checkpoint_job=nil
    local checkpoint_verified,checkpoint_epoch=false,nil
    local selection_job=nil
    local selection_result=nil
    local export_job=nil
    local KEY_FIELDS={"cal","cost","pair","profile","texture","bridge","recent","short","scene","global","benchmark"}
    local VERSION="FPSM23" -- compatible with older snapshots; new optional tail fields
    -- Bounded forever, even if the player never turns the mod off.
    local MODEL_CAP={cal=512,cost=192,pair=384,profile=96,texture=96,
        bridge=64,recent=24,short=96,scene=96,global=96,benchmark=96}
    local ROLLING_MISSIONS=12
    local MAX_GLOBAL_CONTEXTS=24
    local MAX_JOURNAL_BYTES=256*1024
    local journal_epoch="legacy" -- changes whenever old journal events are compacted
    local journal_bytes=0
    local compact_job=nil
    local sequence=0
    local function admit(kind,key)
        local collection=models[kind]
        if collection[key]~=nil then return end
        local n,oldest_key,oldest_seq=0,nil,math.huge
        for k,item in pairs(collection) do
            n=n+1
            local age=type(item)=="table" and tonumber(item.updated) or 0
            if age<oldest_seq then oldest_seq=age;oldest_key=k end
        end
        if n>=(MODEL_CAP[kind] or 64) and oldest_key then
            collection[oldest_key]=nil
        end
    end
    local function touch(v)
        sequence=sequence+1
        v.updated=sequence
    end
    -- Fixed-size rolling cohort; no entire mission records or renderer strings.
    local function window_push(v,avg,low1,low01,hitch)
        local w=v.window
        if not w then w={};v.window=w end
        if #w>=ROLLING_MISSIONS then table.remove(w,1) end
        w[#w+1]={avg,low1,low01,hitch}
        local x,y,z=0,0,0
        for i=1,#w do x=x+w[i][1];y=y+w[i][2];z=z+w[i][3] end
        v.recent_avg=x/#w
        v.recent_low1=y/#w
        v.recent_low01=z/#w
        v.recent_n=#w
    end
    local function pack_window(v)
        local entries={}
        for i=1,#(v.window or {}) do
            local w=v.window[i]
            entries[#entries+1]=fmt("%.3f,%.3f,%.3f,%.3f",w[1],w[2],w[3],w[4])
        end
        return table.concat(entries,";")
    end
    local function unpack_window(v,serialized)
        if type(serialized)~="string" or serialized=="" or serialized=="N/A" then return end
        for row in serialized:gmatch("[^;]+") do
            local a,b,c,d=row:match("^([%d.eE+%-]+),([%d.eE+%-]+),([%d.eE+%-]+),([%d.eE+%-]+)$")
            if a and tonumber(a) and tonumber(b) and tonumber(c) and tonumber(d) then
                window_push(v,tonumber(a),tonumber(b),tonumber(c),tonumber(d))
            end
        end
    end
    local function sanitize(x)
        if x==nil then return "N/A" end
        if type(x)=="number" then return fmt("%.14g",x) end
        if type(x)=="boolean" then return x and "true" or "false" end
        return tostring(x):gsub("[\t\r\n]","_")
    end
    local function f(x) return tonumber(x) or 0 end
    -- Snapshot/TSV files are written by Windows. Some DMF file adapters
    -- normalize CRLF in text mode, others return the trailing CR verbatim.
    -- The checksum is over text WITHOUT the line-ending characters.
    local function normalize_line(line)
        if type(line)=="string" and line:sub(-1)=="\r" then
            return line:sub(1,-2)
        end
        return line
    end
    local function pieces(s)
        local out={}
        for part in (s.."\t"):gmatch("(.-)\t") do out[#out+1]=part end
        return out
    end
    local function joined(...) 
        local fields={}
        for i=1,select("#",...) do fields[i]=sanitize(select(i,...)) end
        return table.concat(fields,"|")
    end
    local function welford(s,value)
        value=tonumber(value)
        if not value then return end
        s.n=s.n+1
        local delta=value-s.mean
        s.mean=s.mean+delta/s.n
        s.m2=s.m2+delta*(value-s.mean)
    end
    local function newstat() return {n=0,mean=0,m2=0} end
    local function stat(mapping,key,value)
        if key==nil or value==nil then return end
        local s=mapping[key]
        if not s then
            local kind=nil
            for _,k in ipairs({"cal","pair"}) do if mapping==models[k] then kind=k end end
            if kind then admit(kind,key) end
            s=newstat();mapping[key]=s
        end
        welford(s,value);touch(s)
        return s
    end
    local function mean_update(m,field,value,n)
        local count=n or m.n
        local old=m[field] or 0
        local delta=value-old
        m[field]=old+delta/count
        local spread="m2_"..field
        m[spread]=(m[spread] or 0)+delta*(value-m[field])
    end
    local function normalized_signature(full,exclude)
        local fields={}
        local ignored=exclude or ""
        for item in ((full or "")..";"):gmatch("(.-);") do
            if item~="" and not item:find("master_render_settings.graphics_quality=",1,true)
                    and not item:find("master_render_settings.texture_quality=",1,true)
                    and (ignored=="" or not item:find("."..ignored.."=",1,true)) then
                fields[#fields+1]=item
            end
        end
        return table.concat(fields,";")
    end
    local function read_pair(s)
        local k={}
        for item in ((s or "")..";"):gmatch("(.-);") do
            local a,b=item:match("^(.-)=(.*)$")
            if a then k[a]=b end
        end
        return k
    end
    -- Global evidence is grouped by ACTUAL renderer, not by the preset label.
    -- Each (map, difficulty, circumstance) stratum contributes equally to
    -- general-gameplay scores. Replaying the same easy map cannot drown out
    -- one demanding context. The raw mission count is still preserved.
    local function global_id(texture,protected,signature)
        local raw=joined(texture,protected,normalized_signature(signature))
        local a,b=7,71
        for i=1,#raw do
            local byte=raw:byte(i)
            a=(a*131+byte)%2147483647
            b=(b*137+byte)%2147483629
        end
        return fmt("G%08x%08x",a,b)
    end
    local function percent_escape(v)
        return sanitize(v):gsub("%%","%%25"):gsub(";","%%3B"):gsub(",","%%2C")
    end
    local function percent_unescape(v)
        return (v or ""):gsub("%%2[Cc]",","):gsub("%%3[Bb]",";"):gsub("%%25","%%")
    end
    local function pack_contexts(v)
        local parts={}
        for key,c in pairs(v.contexts or {}) do
            parts[#parts+1]=table.concat({percent_escape(key),sanitize(c.n),sanitize(c.avg),
                sanitize(c.low1),sanitize(c.low01),sanitize(c.hitch),
                sanitize(c.m2_avg or 0),sanitize(c.m2_low01 or 0),
                sanitize(c.updated or 0)},",")
        end
        table.sort(parts)
        return table.concat(parts,";")
    end
    local function unpack_contexts(v,packed)
        v.contexts={};v.ctx_count=0
        for entry in ((packed or "")..";"):gmatch("(.-);") do
            if entry~="" and v.ctx_count<MAX_GLOBAL_CONTEXTS then
                local cols={}
                for x in (entry..","):gmatch("(.-),") do cols[#cols+1]=x end
                if #cols==9 and tonumber(cols[2]) and tonumber(cols[3]) then
                    local k=percent_unescape(cols[1])
                    if not v.contexts[k] then v.ctx_count=v.ctx_count+1 end
                    v.contexts[k]={n=f(cols[2]),avg=f(cols[3]),low1=f(cols[4]),
                        low01=f(cols[5]),hitch=f(cols[6]),m2_avg=f(cols[7]),
                        m2_low01=f(cols[8]),updated=f(cols[9])}
                end
            end
        end
    end
    local function pack_drift(v)
        local parts={}
        for i=1,min(3,#(v.drift_rows or {})) do
            local d=v.drift_rows[i]
            parts[#parts+1]=table.concat({percent_escape(d[1]),sanitize(d[2]),
                sanitize(d[3]),sanitize(d[4]),sanitize(d[5]),
                sanitize(d[6]),sanitize(d[7]),sanitize(d[8])},",")
        end
        return table.concat(parts,";")
    end
    local function unpack_drift(v,packed)
        v.drift_rows={}
        for row in ((packed or "")..";"):gmatch("(.-);") do
            if row~="" and #v.drift_rows<3 then
                local cols={}
                for x in (row..","):gmatch("(.-),") do cols[#cols+1]=x end
                if #cols==8 and tonumber(cols[2]) then
                    v.drift_rows[#v.drift_rows+1]={percent_unescape(cols[1]),
                        f(cols[2]),f(cols[3]),f(cols[4]),f(cols[5]),
                        f(cols[6]),f(cols[7]),f(cols[8])}
                end
            end
        end
    end
    local function make_global(id,texture,protected,signature)
        return {id=id,texture=texture,protected=protected,
            signature=normalized_signature(signature),n=0,avg=0,low1=0,
            low01=0,hitch=0,m2_avg=0,m2_low01=0,regime=0,
            contexts={},ctx_count=0,window={},recent_n=0,
            drift_count=0,drift_direction=0}
    end
    local function accumulate_global(g,context,fps,low,tail,stall)
        g.n=g.n+1
        mean_update(g,"avg",fps);mean_update(g,"low1",low)
        mean_update(g,"low01",tail);mean_update(g,"hitch",stall)
        window_push(g,fps,low,tail,stall)
        local c=g.contexts[context]
        if not c then
            if (g.ctx_count or 0)>=MAX_GLOBAL_CONTEXTS then
                local oldest,stamp=nil,math.huge
                for k,x in pairs(g.contexts) do
                    if (x.updated or 0)<stamp then oldest=k;stamp=x.updated or 0 end
                end
                if oldest then g.contexts[oldest]=nil;g.ctx_count=g.ctx_count-1 end
            end
            c={n=0,avg=0,low1=0,low01=0,hitch=0,m2_avg=0,m2_low01=0}
            g.contexts[context]=c;g.ctx_count=(g.ctx_count or 0)+1
        end
        c.n=c.n+1
        mean_update(c,"avg",fps);mean_update(c,"low1",low)
        mean_update(c,"low01",tail);mean_update(c,"hitch",stall)
        touch(g)
        c.updated=sequence
    end
    local function benchmark_update(texture,protected,signature,fps)
        local id=global_id(texture,protected,signature)
        local canonical=normalized_signature(signature)
        local b=models.benchmark[id]
        if b and (b.texture~=texture or b.protected~=protected
                or b.signature~=canonical) then return end
        if not b then
            admit("benchmark",id)
            b={texture=texture,protected=protected,signature=canonical,
                avg=f(fps),n=1}
            models.benchmark[id]=b
        end
        touch(b)
    end
    function M:has_tier_baseline(texture,protected)
        if not loaded then return false end
        for _,b in pairs(models.benchmark) do
            if b.texture==texture and b.protected==protected then return true end
        end
        return false
    end
    function M:baseline_seen(texture,protected,signature)
        if not loaded then return nil end
        local b=models.benchmark[global_id(texture,protected,signature)]
        if b and b.texture==texture and b.protected==protected
                and b.signature==normalized_signature(signature) then
            return b.avg
        end
        return nil
    end
    local function global_update(context,texture,protected,signature,avg,low1,low01,hitch)
        local id=global_id(texture,protected,signature)
        local g=models.global[id]
        local canonical=normalized_signature(signature)
        if g and (g.texture~=texture or g.protected~=protected
                or g.signature~=canonical) then
            -- A hash collision must NEVER mix distinct renderer configurations.
            return
        end
        if not g then
            admit("global",id)
            g=make_global(id,texture,protected,signature)
            models.global[id]=g
        end
        local fps,low,tail,stall=f(avg),f(low1),f(low01),f(hitch)
        local c=g.contexts[context]
        local candidate=false
        local direction=0
        local refavg,reflow,refsigma=0,0,0
        -- Compare the new run ONLY against a previously observed identical
        -- map/difficulty. A new or harder map cannot masquerade as new GPU.
        if c and c.n>=4 and c.avg>0 and c.low01>0 and g.n>=8 then
            local prior=g.drift_rows or {}
            for i=1,#prior do
                if prior[i][1]==context then
                    refavg,reflow,refsigma=prior[i][6],prior[i][7],prior[i][8]
                    break
                end
            end
            if refavg==0 then
                refavg,reflow=c.avg,c.low01
                refsigma=sqrt(max(0,(c.m2_avg or 0)/max(1,c.n-1)))
            end
            local delta=fps-refavg
            direction=delta>0 and 1 or -1
            candidate=abs(delta)>=max(refavg*.28,2*refsigma)
                and ((tail-reflow)*direction)>reflow*.12
        end
        if candidate then
            if g.drift_direction~=direction then
                g.drift_rows={};g.drift_count=0
            end
            g.drift_direction=direction
            g.drift_count=(g.drift_count or 0)+1
            g.drift_rows=g.drift_rows or {}
            g.drift_rows[#g.drift_rows+1]={context,fps,low,tail,stall,
                refavg,reflow,refsigma}
            if #g.drift_rows>3 then table.remove(g.drift_rows,1) end
            if g.drift_count>=3 then
                local rows=g.drift_rows
                local count=(g.regime or 0)+1
                models.global[id]=make_global(id,texture,protected,signature)
                g=models.global[id]
                g.regime=count
                for i=1,#rows do
                    local d=rows[i]
                    accumulate_global(g,d[1],d[2],d[3],d[4],d[5])
                end
                return
            end
        else
            g.drift_count=0;g.drift_direction=0;g.drift_rows=nil
        end
        accumulate_global(g,context,fps,low,tail,stall)
    end
    local function global_macro(g)
        local x={id=g.id,texture=g.texture,protected=g.protected,
            signature=g.signature,n=g.n,contexts=0,verified_contexts=0,
            avg=0,low1=0,low01=0,hitch=0,low01_worst=math.huge,
            avg_worst=math.huge,recent_avg=g.recent_avg or 0,
            recent_low01=g.recent_low01 or 0,regime=g.regime or 0}
        for _,c in pairs(g.contexts or {}) do
            if c.n>0 then
                x.contexts=x.contexts+1
                x.avg=x.avg+c.avg;x.low1=x.low1+c.low1
                x.low01=x.low01+c.low01;x.hitch=x.hitch+c.hitch
                x.avg_worst=min(x.avg_worst,c.avg)
                -- A single observation contributes to an overview, but never
                -- promotes the result into a verified recommendation.
                local ci=0
                if c.n>=2 then
                    x.verified_contexts=x.verified_contexts+1
                    ci=1.96*sqrt(max(0,c.m2_low01 or 0)/max(1,c.n-1)/c.n)
                end
                x.low01_worst=min(x.low01_worst,c.low01-ci)
            end
        end
        if x.contexts>0 then
            for _,k in ipairs({"avg","low1","low01","hitch"}) do
                x[k]=x[k]/x.contexts
            end
        else
            x.avg_worst=0;x.low01_worst=0
        end
        x.eligible=x.n>=6 and x.contexts>=2 and x.verified_contexts>=2
            and x.avg>=60 and x.low1>=48 and x.low01>=30
            and x.low01_worst>=30
        -- Keep a preliminary overview even when the exposure is too small.
        x.provisional=not x.eligible
        return x
    end
    function M:general_rank(protected)
        if not loaded then return {} end
        local list={}
        for _,g in pairs(models.global) do
            if not protected or g.protected==protected then
                local x=global_macro(g)
                local q=0
                local lv={off=0,low=1,medium=2,high=3,extreme=4}
                local weights={ambient_occlusion_quality=2.5,
                    volumetric_fog_quality=2.5,light_quality=3.5,gi_quality=3,
                    ssr_quality=1.8,lod_object_multiplier=1.8,
                    lod_scatter_density=1.5}
                local fields=read_pair(x.signature)
                for setting,w in pairs(weights) do
                    local v=fields["master_render_settings."..setting]
                        or fields["render_settings."..setting]
                    q=q+(tonumber(v) or lv[v] or 0)*w
                end
                q=q+(({low=0,medium=3,high=6})[x.texture] or 0)
                x.quality=q
                x.score=q*.8+x.avg*.16+x.low01*.11
                    +x.low01_worst*.09-x.hitch*.35
                list[#list+1]=x
            end
        end
        table.sort(list,function(a,b)
            if a.eligible~=b.eligible then return a.eligible end
            if a.score~=b.score then return a.score>b.score end
            return a.n>b.n
        end)
        return list
    end
    function M:general_status()
        return self:general_rank()
    end
    local function calkey(method,texture,id,old,new,remaining,protected)
        -- v22 cal_history_key ends a Lua table constructor with clean(), whose
        -- gsub returns TWO values (the text and substitutions count, normally 0).
        -- Preserve that historical '|0' suffix or completed tests repeat.
        return joined(method,texture,id,old,new,remaining,protected).."|0"
    end
    local function cost_update(key,avg,low,low01)
        if not key then return end
        local a=models.cost[key]
        if not a then
            admit("cost",key)
            a={n=0,avg=0,low=0,low01=0,m2_avg=0,m2_low01=0};models.cost[key]=a
        end
        touch(a)
        a.n=a.n+1
        mean_update(a,"avg",f(avg))
        mean_update(a,"low",f(low))
        mean_update(a,"low01",f(low01))
    end
    local function pair_update(key,value)
        stat(models.pair,key,value)
    end
    local function mission_update(map,texture,protected,signature,avg,low1,low01,hitch,count,sec,qualified,remember)
        if not qualified or not tonumber(low01) or not tonumber(avg) then return end
        local canonical=normalized_signature(signature)
        local key=joined(map,texture,protected,canonical)
        local a=models.profile[key]
        if not a then
            admit("profile",key)
            a={map=map,texture=texture,protected=protected,signature=canonical,
                n=0,avg=0,low1=0,low01=0,hitch=0,m2_avg=0,m2_low01=0,
                drift_count=0,drift_direction=0,regime=0}
            models.profile[key]=a
        end
        local fps,low,tail,stall=f(avg),f(low1),f(low01),f(hitch)
        -- A large persistent shift under the SAME map/renderer context is
        -- evidence of a performance-regime change, not proof of new hardware.
        -- Three comparable missions are required, never a single spike.
        if a.n>=8 and a.avg>0 and a.low01>0 then
            local sigma=sqrt(max(0,(a.m2_avg or 0)/max(1,a.n-1)))
            local old_count=a.drift_count or 0
            local reference=old_count>0 and a.drift_reference or a.avg
            local reference_low=old_count>0 and a.drift_reference_low or a.low01
            local spread=old_count>0 and a.drift_sigma or sigma
            local delta=fps-reference
            local direction=delta>0 and 1 or -1
            local candidate=abs(delta)>=max(reference*0.30,2.5*spread)
                and ((tail-reference_low)*direction)>reference_low*0.12
            if candidate then
                if a.drift_direction~=direction then old_count=0 end
                if old_count==0 then
                    a.drift_reference=a.avg;a.drift_reference_low=a.low01
                    a.drift_sigma=sigma
                end
                a.drift_direction=direction
                a.drift_count=old_count+1
                if old_count==0 then a.drift_rows={} end
                a.drift_rows=a.drift_rows or {}
                a.drift_rows[#a.drift_rows+1]={fps,low,tail,stall}
                if #a.drift_rows>3 then table.remove(a.drift_rows,1) end
                if a.drift_count>=3 then
                    -- Existing long-run average should not obscure a true
                    -- sustained shift for hundreds of subsequent missions.
                    a.n=0;a.avg=0;a.low1=0;a.low01=0;a.hitch=0
                    a.m2_avg=0;a.m2_low01=0
                    a.regime=(a.regime or 0)+1
                    a.window={};a.recent_n=0
                    -- The first two confirming missions belong to the NEW
                    -- performance regime, not the discarded old average.
                    local retained=a.drift_rows or {}
                    for i=1,#retained-1 do
                        local v=retained[i]
                        a.n=a.n+1
                        mean_update(a,"avg",v[1]);mean_update(a,"low1",v[2])
                        mean_update(a,"low01",v[3]);mean_update(a,"hitch",v[4])
                        window_push(a,v[1],v[2],v[3],v[4])
                    end
                    a.drift_count=0;a.drift_direction=0;a.drift_rows=nil
                    a.drift_reference=nil;a.drift_reference_low=nil;a.drift_sigma=nil
                end
            else
                a.drift_count=0;a.drift_direction=0;a.drift_rows=nil
                a.drift_reference=nil;a.drift_reference_low=nil;a.drift_sigma=nil
            end
        end
        touch(a)
        a.n=a.n+1
        mean_update(a,"avg",fps)
        mean_update(a,"low1",low)
        mean_update(a,"low01",tail)
        mean_update(a,"hitch",stall)
        window_push(a,fps,low,tail,stall)
        local tkey=joined(map,protected,normalized_signature(signature))
        local tkey_full=joined(tkey,texture)
        local t=models.texture[tkey_full]
        if not t then
            admit("texture",tkey_full)
            t={key=tkey,texture=texture,map=map,protected=protected,
                n=0,avg=0,low1=0,low01=0,hitch=0,m2_avg=0,m2_low01=0,
                vram_n=0,vram_mean=0,vram_max=0}
            models.texture[tkey_full]=t
        end
        -- Keep texture comparisons responsive after a confirmed local change.
        if a.regime and a.regime>(t.regime or 0) then
            t.n=0;t.avg=0;t.low1=0;t.low01=0;t.hitch=0
            t.m2_avg=0;t.m2_low01=0;t.regime=a.regime
        end
        touch(t)
        t.n=t.n+1
        mean_update(t,"avg",f(avg))
        mean_update(t,"low1",f(low1))
        mean_update(t,"low01",f(low01))
        mean_update(t,"hitch",f(hitch))
        -- One global update per QUALIFIED mission, never per window.
        global_update(map,texture,protected,signature,avg,low1,low01,hitch)
        if remember then
            local context=joined(map,texture,protected)
            local list=models.recent[context]
            if not list then admit("recent",context);list={};models.recent[context]=list end
            touch(list)
            list[#list+1]={context="mission",map=map,texture=texture,
                protected=protected,signature=signature,avg=f(avg),low1=f(low1),
                low01=f(low01),hitch_min=f(hitch),count=f(count),seconds=f(sec)}
            if #list>2 then table.remove(list,1) end
        end
    end
    local function short_update(map,texture,protected,signature,avg,low1,count,sec)
        -- Short data is intentionally segregated: NO 0.1% LOW, NEVER Auto.
        if (tonumber(count) or 0)<900 or (tonumber(sec) or 0)<20 then return end
        local k=joined(map,texture,protected,signature)
        local a=models.short[k]
        if not a then admit("short",k);a={n=0,avg=0,low1=0,map=map,texture=texture};models.short[k]=a end
        touch(a);a.n=a.n+1
        mean_update(a,"avg",f(avg));mean_update(a,"low1",f(low1))
    end
    local function scene_update(map,texture,phase,avg,low1,count,sec,signature)
        -- Classification is derived from frametimes, not inferred enemies.
        if (tonumber(count) or 0)<300 or (tonumber(sec) or 0)<10 then return end
        local k=joined(map,texture,phase,signature)
        local a=models.scene[k]
        if not a then
            admit("scene",k)
            a={n=0,avg=0,low1=0,map=map,texture=texture,phase=phase}
            models.scene[k]=a
        end
        touch(a);a.n=a.n+1
        mean_update(a,"avg",f(avg));mean_update(a,"low1",f(low1))
    end
    local function bridge_update(key,mg,mission)
        local a=models.bridge[key]
        if not a then admit("bridge",key);a={n=0,mg=0,mission=0,m2_mission=0};models.bridge[key]=a end
        touch(a);a.n=a.n+1
        mean_update(a,"mg",f(mg))
        mean_update(a,"mission",f(mission))
    end
    function M:observe(kind,p,from_journal)
        -- While migrating, new live rows are written to TSV but are applied
        -- ONLY by the sequential replay. Otherwise they would count twice.
        if not loaded and (not migration or not from_journal) then return end
        -- p includes kind in column 1 and timestamp in column 2.
        if kind=="CAL_RESULT" and #p>=16 and tonumber(p[9]) then
            stat(models.cal,calkey(p[16],p[3],p[4],p[5],p[6],p[14],p[15]),p[9])
        elseif kind=="CAL_PAIR_RESULT" and #p>=12 and tonumber(p[7]) then
            pair_update(joined(p[11],p[3],p[4],p[9],p[10]),p[7])
        elseif kind=="COST" and #p>=6 and tonumber(p[4]) then
            cost_update(p[3],p[4],p[5],p[6])
        elseif (kind=="PRESET_BASELINE_V27" or kind=="CUSTOM_BASELINE_V41")
                and #p>=11 and p[8]=="VALID"
                and tonumber(p[5]) and tonumber(p[6]) then
            benchmark_update(p[4],p[10],p[9],(f(p[5])+f(p[6]))/2)
        elseif kind=="SAMPLE" and #p>=13 and p[13]=="QUALIFIED" then
            mission_update(p[3],p[4],p[5],p[6],p[7],p[8],p[9],p[10],p[11],p[12],true,true)
        elseif kind=="MISSION_SHORT_V26" and #p>=10 and tonumber(p[7]) then
            short_update(p[3],p[4],p[5],p[6],p[7],p[8],p[9],p[10])
        elseif kind=="MISSION_PROFILE_DEF_V34" and #p>=7 then
            local id=p[3]
            if not profile_catalog[id] then
                if catalog_count>=128 then
                    local oldest=next(profile_catalog)
                    if oldest then profile_catalog[oldest]=nil;catalog_count=catalog_count-1 end
                end
                catalog_count=catalog_count+1
            end
            profile_catalog[id]={map=p[4],texture=p[5],protected=p[6],signature=p[7]}
            return
        elseif kind=="MISSION_CONFIG_REF_V34" and #p>=4 then
            local token,profile=p[3],profile_catalog[p[4]]
            if profile then
                mission_profiles[token]=profile
                mission_window_signatures[token]=profile.signature
                mission_token_context[token]=joined(profile.map,profile.protected,
                    normalized_signature(profile.signature),profile.texture)
            end
            return
        elseif kind=="MISSION_CONFIG_V32" and #p>=7 then
            -- One full renderer signature per mission, never per 30s window.
            mission_window_signatures[p[3]]=p[7]
            mission_token_context[p[3]]=joined(p[4],p[6],normalized_signature(p[7]),p[5])
            mission_profiles[p[3]]={map=p[4],texture=p[5],protected=p[6],signature=p[7]}
            return
        elseif kind=="MISSION_RESULT_V33" and #p>=12 then
            local token=p[3]
            local profile=mission_profiles[token]
            if profile then
                local qualifies=p[10]=="QUALIFIED"
                if qualifies then
                    mission_update(profile.map,profile.texture,profile.protected,
                        profile.signature,p[4],p[5],p[6],p[7],p[8],p[9],true,true)
                    local key=joined(profile.map,profile.protected,
                        normalized_signature(profile.signature),profile.texture)
                    local t=models.texture[key]
                    local used,budget=tonumber(p[11]),tonumber(p[12])
                    if t and used and budget and budget>0 and used>=0 then
                        local ratio=used/budget
                        if ratio>=0 and ratio<100 then
                            t.vram_n=(t.vram_n or 0)+1
                            t.vram_mean=(t.vram_mean or 0)
                                +(ratio-(t.vram_mean or 0))/t.vram_n
                            t.vram_max=max(t.vram_max or 0,ratio)
                        end
                    end
                else
                    short_update(profile.map,profile.texture,profile.protected,
                        profile.signature,p[4],p[5],p[8],p[9])
                end
            end
            if type(api.on_mission_observed)=="function" then pcall(api.on_mission_observed,token,profile~=nil) end
            mission_profiles[token]=nil
            mission_token_context[token]=nil
            mission_window_signatures[token]=nil
        elseif kind=="MISSION_WINDOW_V26" and #p>=14 then
            local sig=p[13]
            if sig=="@"..p[3] then sig=mission_window_signatures[p[3]] end
            if sig then scene_update(p[4],p[5],p[7],p[9],p[10],p[11],p[12],sig) end
        elseif kind=="MG_MISSION_BRIDGE" and #p>=12 and tonumber(p[8]) then
            bridge_update(joined(p[3],p[4],p[5],p[6],p[7]),p[8],p[9])
        elseif kind=="MISSION_PROFILE" and #p>=7 then
            mission_token_context[p[3]]=joined(p[4],p[6],normalized_signature(p[7]),p[5])
            return
        elseif kind=="MISSION_VRAM" and #p>=6 then
            local key=mission_token_context[p[3]]
            local used,budget=tonumber(p[5]),tonumber(p[6])
            local t=key and models.texture[key]
            if t and used and budget and budget>0 and used>=0 then
                local ratio=used/budget
                if ratio>=0 and ratio<100 then
                    t.vram_n=(t.vram_n or 0)+1
                    t.vram_mean=(t.vram_mean or 0)
                        +(ratio-(t.vram_mean or 0))/t.vram_n
                    t.vram_max=max(t.vram_max or 0,ratio)
                end
            end
            mission_token_context[p[3]]=nil
            mission_window_signatures[p[3]]=nil
        else
            return
        end
        -- Never serialize large checkpoints in the middle of a controlled
        -- FPS window. Durable source events are already safely appended to TSV.
        -- Checkpoints are written in hub / after calibration / on shutdown.
        dirty=dirty+1
    end
    local function checksum(hash,line)
        for i=1,#line do hash=(hash*31+line:byte(i))%2147483647 end
        return hash
    end
    local function filepaths()
        local prefix=(path or ""):gsub("%.tsv$", "")
        return prefix.."_model_A.tsv",prefix.."_model_B.tsv"
    end
    local function openfile(name,mode)
        if not io_api or type(io_api.open)~="function" then return nil end
        local ok,v=pcall(io_api.open,name,mode)
        return ok and v or nil
    end
    -- The legacy implementation parsed both A/B checkpoints in ONE call.
    -- A long history could freeze the Hub even though journal replay was
    -- already limited. One line is checked/summed per counted pump iteration.
    local function begin_slot(name)
        local file=openfile(name,"r")
        if not file then return nil end
        local ok,head=pcall(file.read,file,"*l")
        if not ok or not head then pcall(file.close,file);return nil end
        head=normalize_line(head)
        local parts=pieces(head)
        if parts[1]~=VERSION or parts[2]~="1"
                or not tonumber(parts[3]) or not tonumber(parts[4]) then
            pcall(file.close,file);return nil
        end
        return {file=file,slot=name,generation=f(parts[3]),offset=f(parts[4]),
            epoch=parts[5] or "legacy",
            storage={cal={},cost={},pair={},profile={},texture={},bridge={},
                recent={},short={},scene={},global={},benchmark={}},digest=checksum(7,head),n=0}
    end
    local function read_slot_row(job,line)
        local storage=job.storage
        local c=pieces(line)
        local tag,key=c[1],c[2]
        if not key then return false end
            if tag=="CAL" or tag=="PAIR" then
                local dest=tag=="CAL" and storage.cal or storage.pair
                if not key or not tonumber(c[3]) or not tonumber(c[4]) then return false end
                dest[key]={n=f(c[3]),mean=f(c[4]),m2=f(c[5])}
            elseif tag=="COST" then
                storage.cost[key]={n=f(c[3]),avg=f(c[4]),low=f(c[5]),low01=f(c[6]),
                    m2_avg=f(c[7]),m2_low01=f(c[8]),m2_low=f(c[9])}
            elseif tag=="PROFILE" then
                local item={n=f(c[3]),avg=f(c[4]),low1=f(c[5]),low01=f(c[6]),
                    hitch=f(c[7]),m2_avg=f(c[8]),m2_low01=f(c[9]),
                    map=c[10],texture=c[11],protected=c[12],signature=c[13],
                    regime=f(c[15]),drift_count=f(c[16]),
                    drift_direction=f(c[17]),drift_reference=f(c[18]),
                    drift_reference_low=f(c[19]),drift_sigma=f(c[20])}
                if c[21] and c[21]~="N/A" then
                    local tmp={};unpack_window(tmp,c[21]);item.drift_rows=tmp.window
                end
                unpack_window(item,c[14])
                storage.profile[key=="~" and joined(c[10],c[11],c[12],c[13]) or key]=item
            elseif tag=="TEXTURE" then
                storage.texture[key=="~" and joined(c[10],c[12]) or key]={
                    n=f(c[3]),avg=f(c[4]),low1=f(c[5]),low01=f(c[6]),
                    hitch=f(c[7]),m2_avg=f(c[8]),m2_low01=f(c[9]),
                    key=c[10],map=c[11],texture=c[12],protected=c[13],
                    vram_n=f(c[14]),vram_mean=f(c[15]),vram_max=f(c[16]),regime=f(c[17])}
            elseif tag=="BENCHMARK" then
                if #c<7 then return false end
                storage.benchmark[key]={texture=c[3],protected=c[4],signature=c[5],
                    avg=f(c[6]),n=f(c[7]),updated=f(c[8])}
            elseif tag=="GLOBAL" then
                if #c<17 then return false end
                local g=make_global(key,c[10],c[11],c[12])
                g.n=f(c[3]);g.avg=f(c[4]);g.low1=f(c[5]);g.low01=f(c[6])
                g.hitch=f(c[7]);g.m2_avg=f(c[8]);g.m2_low01=f(c[9])
                unpack_window(g,c[13]);unpack_contexts(g,c[14])
                g.regime=f(c[15]);g.drift_count=f(c[16]);g.drift_direction=f(c[17])
                unpack_drift(g,c[18]);g.updated=f(c[19])
                storage.global[key]=g
            elseif tag=="BRIDGE" then
                storage.bridge[key]={n=f(c[3]),mg=f(c[4]),mission=f(c[5]),m2_mission=f(c[6])}
            elseif tag=="SHORT" then
                storage.short[key]={n=f(c[3]),avg=f(c[4]),low1=f(c[5]),
                    map=c[6],texture=c[7]}
            elseif tag=="SCENE" then
                storage.scene[key]={n=f(c[3]),avg=f(c[4]),low1=f(c[5]),
                    map=c[6],texture=c[7],phase=c[8]}
            elseif tag=="RECENT" then
                local proper=key=="~" and joined(c[3],c[4],c[5]) or key
                local list=storage.recent[proper] or {}
                storage.recent[proper]=list
                list[#list+1]={context="mission",map=c[3],texture=c[4],protected=c[5],
                    signature=c[6],avg=f(c[7]),low1=f(c[8]),low01=f(c[9]),
                    hitch_min=f(c[10]),count=f(c[11]),seconds=f(c[12])}
            else return false end
        job.digest=checksum(job.digest,line)
        job.n=job.n+1
        return job.n<=2000000
    end
    local function stop_slot(job)
        if job and job.file then pcall(job.file.close,job.file);job.file=nil end
    end
    -- Read only the newest valid candidate. Inspect both tiny headers first;
    -- the older checkpoint is read only when the newer is broken/unusable.
    -- This avoids holding two full decoded models in memory on normal boot.
    local function restore_pump(limit)
        local job=restore_job
        if not job then return 0 end
        local used=0
        while used<limit and job do
            if job.stage==1 then
                job.slot_a=begin_slot(job.a)
                used=used+1 -- budget includes header read
                job.stage=2
            elseif job.stage==2 then
                job.slot_b=begin_slot(job.b)
                used=used+1
                local a,b=job.slot_a,job.slot_b
                if a and a.epoch==job.epoch and a.offset>job.size then stop_slot(a);a=nil end
                if b and b.epoch==job.epoch and b.offset>job.size then stop_slot(b);b=nil end
                if b and (not a or b.generation>a.generation) then
                    job.current=b;job.fallback=a
                else
                    job.current=a;job.fallback=b
                end
                job.slot_a=nil;job.slot_b=nil
                job.stage=3
            elseif job.stage==3 then
                local slot=job.current
                if not slot then
                    job.current=job.fallback;job.fallback=nil
                    if job.current then job.stage=4 else job.stage=5 end
                else
                    local ok,line=pcall(slot.file.read,slot.file,"*l")
                    used=used+1
                    if not ok or not line then
                        stop_slot(slot);job.current=nil
                    else
                        line=normalize_line(line)
                        local fields=pieces(line)
                        if fields[1]=="END" then
                            if tonumber(fields[2])==slot.generation
                                    and tonumber(fields[3])==slot.n
                                    and tonumber(fields[4])==slot.digest then
                                job.best={generation=slot.generation,
                                    offset=slot.offset,epoch=slot.epoch,
                                    storage=slot.storage,slot=slot.slot}
                                stop_slot(job.fallback);job.fallback=nil
                                job.stage=5
                            end
                            stop_slot(slot);job.current=nil
                        elseif not read_slot_row(slot,line) then
                            stop_slot(slot);job.current=nil
                        end
                    end
                end
            elseif job.stage==4 then
                -- Fallback is the former slot A/B; retry exactly once.
                job.stage=3
            else
                local selected=job.best
                if selected then
                    models=selected.storage
                    for _,item in pairs(models.benchmark or {}) do
                        sequence=max(sequence,item.updated or 0)
                    end
                    for _,item in pairs(models.global or {}) do
                        sequence=max(sequence,item.updated or 0)
                        for _,c in pairs(item.contexts or {}) do
                            sequence=max(sequence,c.updated or 0)
                        end
                    end
                    generation=selected.generation
                    offset=selected.offset
                    snapshot_slot=selected.slot
                    checkpoint_verified=true;checkpoint_epoch=selected.epoch
                end
                stop_slot(job.current);stop_slot(job.fallback)
                local from=selected and selected.epoch==job.epoch
                    and selected.offset or 0
                local seek_ok=pcall(job.log.seek,job.log,"set",from)
                if not seek_ok then
                    pcall(job.log.close,job.log)
                    model_error="Source seek failed after snapshot scan"
                    restore_job=nil
                    return used
                end
                migration=job.log
                restore_job=nil
                job=nil
            end
        end
        return used
    end
    local function write_model(name,gen,pos)
        local file=openfile(name,"w")
        if not file then return false,"Cannot open model snapshot" end
        local hash=7
        local n=0
        local ok,err=pcall(function()
            local function put(line,final)
                local result,message=file:write(line.."\n")
                if not result then error(message or "Model snapshot write failed") end
                if not final then hash=checksum(hash,line);n=n+1 end
            end
            local head=table.concat({VERSION,"1",gen,pos,journal_epoch},"\t")
            local result,message=file:write(head.."\n")
            if not result then error(message or "Header write failed") end
            hash=checksum(hash,head)
            local function each(tbl,fn)
                local keys={}
                for k in pairs(tbl) do keys[#keys+1]=k end
                table.sort(keys)
                for i=1,#keys do
                    local key=keys[i]
                    fn(key,tbl[key])
                end
            end
            each(models.cal,function(k,v)
                put(table.concat({"CAL",sanitize(k),sanitize(v.n),sanitize(v.mean),sanitize(v.m2)},"\t"))
            end)
            each(models.pair,function(k,v)
                put(table.concat({"PAIR",sanitize(k),sanitize(v.n),sanitize(v.mean),sanitize(v.m2)},"\t"))
            end)
            each(models.cost,function(k,v)
                put(table.concat({"COST",sanitize(k),sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low),sanitize(v.low01),sanitize(v.m2_avg),
                    sanitize(v.m2_low01),sanitize(v.m2_low)},"\t"))
            end)
            each(models.profile,function(k,v)
                put(table.concat({"PROFILE","~",sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low1),sanitize(v.low01),sanitize(v.hitch),
                    sanitize(v.m2_avg),sanitize(v.m2_low01),sanitize(v.map),
                    sanitize(v.texture),sanitize(v.protected),sanitize(v.signature),
                    sanitize(pack_window(v)),sanitize(v.regime or 0),
                    sanitize(v.drift_count or 0),sanitize(v.drift_direction or 0),
                    sanitize(v.drift_reference or 0),sanitize(v.drift_reference_low or 0),
                    sanitize(v.drift_sigma or 0),
                    sanitize(pack_window({window=v.drift_rows}))},"\t"))
            end)
            each(models.texture,function(k,v)
                put(table.concat({"TEXTURE","~",sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low1),sanitize(v.low01),sanitize(v.hitch),
                    sanitize(v.m2_avg),sanitize(v.m2_low01),sanitize(v.key),
                    sanitize(v.map),sanitize(v.texture),sanitize(v.protected),
                    sanitize(v.vram_n),sanitize(v.vram_mean),sanitize(v.vram_max),
                    sanitize(v.regime or 0)},"\t"))
            end)
            each(models.benchmark,function(k,v)
                put(table.concat({"BENCHMARK",sanitize(k),sanitize(v.texture),
                    sanitize(v.protected),sanitize(v.signature),sanitize(v.avg),
                    sanitize(v.n),sanitize(v.updated or 0)},"\t"))
            end)
            each(models.global,function(k,v)
                put(table.concat({"GLOBAL",sanitize(k),sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low1),sanitize(v.low01),sanitize(v.hitch),
                    sanitize(v.m2_avg),sanitize(v.m2_low01),sanitize(v.texture),
                    sanitize(v.protected),sanitize(v.signature),sanitize(pack_window(v)),
                    sanitize(pack_contexts(v)),sanitize(v.regime or 0),
                    sanitize(v.drift_count or 0),sanitize(v.drift_direction or 0),
                    sanitize(pack_drift(v)),sanitize(v.updated or 0)},"\t"))
            end)
            each(models.bridge,function(k,v)
                put(table.concat({"BRIDGE",sanitize(k),sanitize(v.n),sanitize(v.mg),
                    sanitize(v.mission),sanitize(v.m2_mission)},"\t"))
            end)
            each(models.short,function(k,v)
                put(table.concat({"SHORT",sanitize(k),sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low1),sanitize(v.map),sanitize(v.texture)},"\t"))
            end)
            each(models.scene,function(k,v)
                put(table.concat({"SCENE",sanitize(k),sanitize(v.n),sanitize(v.avg),
                    sanitize(v.low1),sanitize(v.map),sanitize(v.texture),
                    sanitize(v.phase)},"\t"))
            end)
            -- Latest 2 raw missions are a temporary in-memory pairing cache;
            -- their full renderer configurations are NOT repeated in A/B.
            put(table.concat({"END",gen,n,hash},"\t"),true)
            if type(file.flush)=="function" then
                local success,message=file:flush()
                if success==nil then error(message or "Model snapshot flush failed") end
            end
        end)
        local close_ok,close_err=pcall(file.close,file)
        if not close_ok then return false,tostring(close_err) end
        if not ok then return false,tostring(err) end
        return true
    end
    -- Hub-only bounded snapshot writer. No sorting, full-table joins or
    -- synchronous model serialization. At most N rows per idle Hub tick;
    -- the other A/B snapshot stays valid until END+checksum are committed.
    local async_stages={"cal","pair","cost","profile","texture","global","benchmark","bridge","short","scene"}
    local async_tags={cal="CAL",pair="PAIR",cost="COST",profile="PROFILE",
        texture="TEXTURE",global="GLOBAL",benchmark="BENCHMARK",bridge="BRIDGE",short="SHORT",scene="SCENE",recent="RECENT"}
    local function encode_async(tag,k,v)
        -- Long renderer configuration is already present in PROFILE/TEXTURE
        -- payloads. Their index keys are reconstructed on reload, not repeated.
        local fields={tag,(sanitize((tag=="PROFILE" or tag=="TEXTURE"
                or tag=="RECENT") and "~" or k))}
        local function push(x) fields[#fields+1]=sanitize(x) end
        if tag=="CAL" or tag=="PAIR" then
            push(v.n);push(v.mean);push(v.m2)
        elseif tag=="COST" then
            for _,f in ipairs({"n","avg","low","low01","m2_avg","m2_low01","m2_low"}) do push(v[f]) end
        elseif tag=="PROFILE" then
            for _,f in ipairs({"n","avg","low1","low01","hitch","m2_avg","m2_low01",
                    "map","texture","protected","signature"}) do push(v[f]) end
            push(pack_window(v));push(v.regime or 0)
            push(v.drift_count or 0);push(v.drift_direction or 0)
            push(v.drift_reference or 0);push(v.drift_reference_low or 0)
            push(v.drift_sigma or 0)
            push(pack_window({window=v.drift_rows}))
        elseif tag=="TEXTURE" then
            for _,f in ipairs({"n","avg","low1","low01","hitch","m2_avg","m2_low01",
                    "key","map","texture","protected","vram_n","vram_mean","vram_max"}) do push(v[f]) end
            push(v.regime or 0)
        elseif tag=="BENCHMARK" then
            for _,name in ipairs({"texture","protected","signature","avg","n",
                    "updated"}) do push(v[name]) end
        elseif tag=="GLOBAL" then
            for _,name in ipairs({"n","avg","low1","low01","hitch","m2_avg",
                    "m2_low01","texture","protected","signature"}) do push(v[name]) end
            push(pack_window(v));push(pack_contexts(v))
            push(v.regime or 0);push(v.drift_count or 0)
            push(v.drift_direction or 0);push(pack_drift(v));push(v.updated or 0)
        elseif tag=="BRIDGE" then
            for _,f in ipairs({"n","mg","mission","m2_mission"}) do push(v[f]) end
        elseif tag=="SHORT" then
            for _,f in ipairs({"n","avg","low1","map","texture"}) do push(v[f]) end
        elseif tag=="SCENE" then
            for _,f in ipairs({"n","avg","low1","map","texture","phase"}) do push(v[f]) end
        elseif tag=="RECENT" then
            for _,f in ipairs({"map","texture","protected","signature","avg","low1",
                    "low01","hitch_min","count","seconds"}) do push(v[f]) end
        end
        return table.concat(fields,"\t")
    end
    function M:journal_epoch_id() return journal_epoch end
    function M:checkpoint_busy() return checkpoint_job~=nil or compact_job~=nil end
    function M:checkpoint_async(force)
        if checkpoint_job then return true end
        if not loaded or not path or (dirty==0 and not force) then return false end
        local log=openfile(path,"r")
        if not log then model_error="Cannot snapshot without readable TSV";return false end
        local ok,pos=pcall(log.seek,log,"end")
        pcall(log.close,log)
        if not ok or type(pos)~="number" then return false end
        local a,b=filepaths()
        local gen=generation+1
        local slot=gen%2==0 and a or b
        local file=openfile(slot,"w")
        if not file then model_error="Cannot create next model slot";return false end
        local head=table.concat({VERSION,"1",gen,pos,journal_epoch},"\t")
        local wrote=file:write(head.."\n")
        if not wrote then pcall(file.close,file);return false end
        journal_bytes=pos
        checkpoint_job={file=file,generation=gen,offset=pos,slot=slot,
            hash=checksum(7,head),n=0,stage=1,key=nil,recent_i=1,dirty_before=dirty,epoch=journal_epoch}
        return true
    end
    function M:pump_checkpoint(max_rows)
        local job=checkpoint_job
        if not job then return false end
        local limit=max(1,min(64,math.floor(tonumber(max_rows) or 24)))
        local lines,bytes={},0
        if job.verify_file then
            local ok,err=pcall(function()
                for _=1,limit do
                    local line=normalize_line(job.verify_file:read("*l"))
                    if not line then error("truncated verification stream") end
                    local fields=pieces(line)
                    if fields[1]=="END" then
                        if tonumber(fields[2])~=job.generation or tonumber(fields[3])~=job.verify_n
                            or tonumber(fields[4])~=job.verify_hash or job.verify_n~=job.n then error("readback checksum/count") end
                        if job.verify_file:read("*l")~=nil then error("trailing snapshot rows") end
                        assert(job.verify_file:close(),"verification close")
                        job.verify_file=nil
                        generation=job.generation;offset=job.offset;snapshot_slot=job.slot
                        checkpoint_verified=true;checkpoint_epoch=job.epoch
                        dirty=max(0,dirty-job.dirty_before);model_error=nil;checkpoint_job=nil
                        break
                    end
                    job.verify_hash=checksum(job.verify_hash,line);job.verify_n=job.verify_n+1
                    if job.verify_n>job.n then error("unexpected snapshot rows") end
                    bytes=bytes+#line+1;if bytes>=8192 then break end
                end
            end)
            if not ok then
                if job.verify_file then pcall(job.verify_file.close,job.verify_file) end
                checkpoint_job=nil;model_error="Snapshot verification failed: "..tostring(err)
                return false
            end
            return true
        end
        local ok,err=pcall(function()
            while #lines<limit and bytes<8192 and job.stage<=#async_stages do
                local kind=async_stages[job.stage]
                local t=models[kind]
                if kind=="recent" and job.key and job.recent_i<=#t[job.key] then
                    local text=encode_async(async_tags[kind],job.key,t[job.key][job.recent_i])
                    lines[#lines+1]=text;bytes=bytes+#text+1
                    job.hash=checksum(job.hash,text);job.n=job.n+1
                    job.recent_i=job.recent_i+1
                else
                    local nextkey=next(t,job.key)
                    if nextkey then
                        job.key=nextkey
                        if kind=="recent" then
                            job.recent_i=1
                        else
                            local text=encode_async(async_tags[kind],nextkey,t[nextkey])
                            lines[#lines+1]=text;bytes=bytes+#text+1
                            job.hash=checksum(job.hash,text);job.n=job.n+1
                        end
                    else
                        job.key=nil;job.recent_i=1;job.stage=job.stage+1
                    end
                end
            end
            if #lines>0 then
                local wrote,message=job.file:write(table.concat(lines,"\n").."\n")
                if not wrote then error(message or "checkpoint write failed") end
            end
            if job.stage>#async_stages then
                local endline=table.concat({"END",job.generation,job.n,job.hash},"\t")
                local wrote,msg=job.file:write(endline.."\n")
                if not wrote then error(msg or "END write failed") end
                local closed,cerr=job.file:close()
                if closed==nil then error(cerr or "checkpoint close failed") end
                local verify=openfile(job.slot,"r")
                if not verify then error("cannot reopen snapshot for verification") end
                job.verify_file=verify
                local header=normalize_line(verify:read("*l"))
                local fields=header and pieces(header) or {}
                if fields[1]~=VERSION or tonumber(fields[3])~=job.generation
                    or tonumber(fields[4])~=job.offset or fields[5]~=job.epoch then error("readback header") end
                job.verify_hash=checksum(7,header);job.verify_n=0
            end
        end)
        if not ok then
            pcall(job.file.close,job.file)
            if job.verify_file then pcall(job.verify_file.close,job.verify_file) end
            checkpoint_job=nil
            model_error="Async model snapshot failed: "..tostring(err)
            return false
        end
        return true
    end
    function M:compact_step(queue_empty)
        if not loaded or not path or restore_job or migration then return false end
        if compact_job then
            local c=compact_job
            if checkpoint_job then return true end
            if generation<c.expected then
                compact_job=nil -- checkpoint failed: never truncate a non-durable log
                return false
            end
            if c.stage==1 then
                c.stage=2;c.expected=generation+1
                if not self:checkpoint_async(true) then compact_job=nil;return false end
                return true
            end
            if c.stage==2 then
                -- Both A and B now contain the exact same durable observations.
                -- No journal append occurs while compact_job is active.
                local epoch=tostring(generation).."_"..tostring(journal_bytes)
                local file=openfile(path,"w")
                if not file then compact_job=nil;model_error="Journal rotation open failed";return false end
                local header="JOURNAL_EPOCH_V34\t"..epoch.."\n"
                local ok=pcall(function()
                    assert(file:write(header))
                    assert(file:close())
                end)
                if not ok then
                    pcall(file.close,file)
                    compact_job=nil;model_error="Journal rotation failed";return false
                end
                journal_epoch=epoch
                journal_bytes=#header
                original_file_size=#header
                offset=0 -- two checkpoints cover ALL events in old epoch
                compact_job=nil
                return true
            end
        end
        if not queue_empty or checkpoint_job or dirty~=0
                or journal_bytes<=MAX_JOURNAL_BYTES then return false end
        compact_job={stage=1,expected=generation+1}
        if not self:checkpoint_async(true) then compact_job=nil;return false end
        return true
    end
    function M:checkpoint(force)
        -- Compatibility callers use the same verified A/B path as the live worker.
        if not loaded or not path then return false end
        if not checkpoint_job and dirty==0 and not force then return true end
        if not checkpoint_job and not self:checkpoint_async(force) then return false end
        local guard=0
        while checkpoint_job and guard<100000 do
            if not self:pump_checkpoint(64) then return false end
            guard=guard+1
        end
        return checkpoint_job==nil and model_error==nil
    end
    local function ingest_line(line)
        local p=pieces(line)
        local kind=p[1]
        if kind=="CAL_RESULT" or kind=="CAL_PAIR_RESULT" or kind=="COST"
                or kind=="SAMPLE" or kind=="MG_MISSION_BRIDGE"
                or kind=="MISSION_PROFILE" or kind=="MISSION_VRAM"
                or kind=="MISSION_SHORT_V26" or kind=="MISSION_WINDOW_V26"
                or kind=="MISSION_CONFIG_V32" or kind=="MISSION_RESULT_V33"
                or kind=="MISSION_PROFILE_DEF_V34"
                or kind=="MISSION_CONFIG_REF_V34"
                or kind=="PRESET_BASELINE_V27"
                or kind=="CUSTOM_BASELINE_V41" then
            M:observe(kind,p,true)
        end
    end
    local function finish_import()
        if migration then pcall(migration.close,migration);migration=nil end
        -- Scene/mission tokens are transient join keys. They are NOT model
        -- history and must not survive a large legacy replay.
        mission_token_context={}
        mission_window_signatures={}
        mission_profiles={}
        loaded=true
        -- Every event after the snapshot offset was replayed. The next commit
        -- replaces one slot, while the other remains an intact fallback.
        -- No reason to create a model file when an empty fresh journal has
        -- nothing to learn. First qualifying observation will request one.
        -- HOTFIX18: leave dirty data for the Hub checkpoint scheduler. Opening
        -- a writable A/B slot from import completion can leave a header-only
        -- file during a long training visit. No eager checkpoint in training.
        -- Standalone callers retain the legacy default unless they explicitly defer.
        if dirty>0 and api.defer_checkpoint_on_import~=true then M:checkpoint_async(true) end
    end
    function M:resume(max_rows)
        if loaded then return true end
        local limit=max(1,min(128,math.floor(tonumber(max_rows) or 24)))
        if restore_job then
            local n=restore_pump(limit)
            limit=limit-n
            if restore_job then return false end
        end
        if not migration then return false end
        while limit>0 do
            local ok,line=pcall(migration.read,migration,"*l")
            if not ok then
                model_error="Source TSV read error; model remains read-only"
                pcall(migration.close,migration);migration=nil
                return false
            end
            if not line then finish_import();return true end
            ingest_line(normalize_line(line))
            imported=imported+1;limit=limit-1
        end
        return false
    end
    function M:open()
        if not path then loaded=true;return true end
        local file=openfile(path,"r")
        if not file then loaded=true;return true end
        local ok,size=pcall(file.seek,file,"end")
        if not ok or type(size)~="number" then
            pcall(file.close,file);model_error="Source seek failed";return false
        end
        original_file_size=size;journal_bytes=size
        if size==0 then
            -- A fresh/cleared journal is a valid empty model. Never disable
            -- learning merely because the player removed previous TSV files.
            pcall(file.close,file)
            loaded=true
            return true
        end
        local first_ok,first=pcall(file.seek,file,"set",0)
        if first_ok then
            local valid,line=pcall(file.read,file,"*l")
            if valid and type(line)=="string" then
                local e=normalize_line(line):match("^JOURNAL_EPOCH_V34\t([^\t]+)$")
                journal_epoch=e or "legacy"
            end
        end
        pcall(file.seek,file,"end")
        local a,b=filepaths()
        restore_job={log=file,size=size,epoch=journal_epoch,
            a=a,b=b,stage=1,current=nil,best=nil}
        -- Not even the first model checksum is processed during open().
        -- A/B validation and appended journal replay are both budgeted by resume().
        return false
    end
    function M:close()
        if restore_job then
            stop_slot(restore_job.current)
            stop_slot(restore_job.fallback)
            stop_slot(restore_job.slot_a)
            stop_slot(restore_job.slot_b)
            if restore_job.log then pcall(restore_job.log.close,restore_job.log) end
            restore_job=nil
        end
        if migration then pcall(migration.close,migration);migration=nil end
        export_job=nil
        if checkpoint_job then
            pcall(checkpoint_job.file.close,checkpoint_job.file)
            if checkpoint_job.verify_file then pcall(checkpoint_job.verify_file.close,checkpoint_job.verify_file) end
            checkpoint_job=nil
        end
        compact_job=nil
    end
    function M:is_ready() return loaded end
    function M:needs_checkpoint() return loaded and dirty>0 end
    function M:status()
        local counts={}
        for i=1,#KEY_FIELDS do
            local key=KEY_FIELDS[i];local n=0
            for _ in pairs(models[key]) do n=n+1 end
            counts[key]=n
        end
        return {ready=loaded,dirty=dirty,generation=generation,offset=offset,imported=imported,
            checkpoint_verified=checkpoint_verified,checkpoint_epoch=checkpoint_epoch,
            checkpoint_verifying=checkpoint_job and checkpoint_job.verify_file~=nil or false,
            checkpoint_busy=checkpoint_job~=nil or compact_job~=nil,
            journal_epoch=journal_epoch,journal_bytes=journal_bytes,
            compacting=compact_job~=nil,
            restore_phase=restore_job and ("slot_"..restore_job.stage)
                or (migration and "journal" or "done"),
            original_file_size=original_file_size,model_error=model_error,
            snapshot_slot=snapshot_slot,keys=counts}
    end
    function M:export_legacy()
        if not loaded then return nil end
        local t={cal_history={},learned={},texture_profiles={},bridge_statistics={},mission_archive={}}
        for k,v in pairs(models.cal) do t.cal_history[k]={n=v.n,mean=v.mean,m2=v.m2} end
        for k,v in pairs(models.cost) do
            t.learned[k]={n=v.n,avg=v.avg,low=v.low,low01=v.low01,
                m2_avg=v.m2_avg,m2_low=v.m2_low,m2_low01=v.m2_low01}
        end
        for _,v in pairs(models.texture) do
            local levels=t.texture_profiles[v.key]
            if not levels then levels={};t.texture_profiles[v.key]=levels end
            levels[v.texture]={n=v.n,avg=v.avg,low1=v.low1,low01=v.low01,
                map=v.map,texture=v.texture,m2_avg=v.m2_avg,m2_low01=v.m2_low01}
        end
        for k,v in pairs(models.bridge) do
            t.bridge_statistics[k]={n=v.n,mg=v.mg,mission=v.mission}
        end
        for k,items in pairs(models.recent) do
            local copy={}
            for i=1,#items do
                local v=items[i]
                copy[i]={context="mission",map=v.map,texture=v.texture,protected=v.protected,
                    signature=v.signature,avg=v.avg,low1=v.low1,low01=v.low01,
                    hitch_min=v.hitch_min,count=v.count,seconds=v.seconds}
            end
            t.mission_archive[k]=copy
        end
        return t
    end
    -- Build legacy calibration caches cooperatively. A model may contain
    -- hundreds/thousands of keys; cloning all tables in one Hub frame causes
    -- allocation spikes even when snapshot file reads are bounded.
    local export_stages={"cal","cost","texture","bridge","recent"}
    function M:export_legacy_chunked(max_keys)
        if not loaded then return nil end
        if not export_job then
            export_job={stage=1,key=nil,result={cal_history={},learned={},
                texture_profiles={},bridge_statistics={},mission_archive={}}}
        end
        local j=export_job
        local left=max(1,min(48,floor(tonumber(max_keys) or 8)))
        while left>0 and j.stage<=#export_stages do
            local kind=export_stages[j.stage]
            local map=models[kind]
            local key,v=next(map,j.key)
            if not key then
                j.stage=j.stage+1
                j.key=nil
            else
                j.key=key;left=left-1
                local out=j.result
                if kind=="cal" then
                    out.cal_history[key]={n=v.n,mean=v.mean,m2=v.m2}
                elseif kind=="cost" then
                    out.learned[key]={n=v.n,avg=v.avg,low=v.low,low01=v.low01,
                        m2_avg=v.m2_avg,m2_low=v.m2_low,m2_low01=v.m2_low01}
                elseif kind=="texture" then
                    local levels=out.texture_profiles[v.key]
                    if not levels then levels={};out.texture_profiles[v.key]=levels end
                    levels[v.texture]={n=v.n,avg=v.avg,low1=v.low1,low01=v.low01,
                        map=v.map,texture=v.texture,m2_avg=v.m2_avg,
                        m2_low01=v.m2_low01}
                elseif kind=="bridge" then
                    out.bridge_statistics[key]={n=v.n,mg=v.mg,mission=v.mission}
                elseif kind=="recent" then
                    local list={}
                    for i=1,min(24,#v) do
                        local a=v[i]
                        list[i]={context="mission",map=a.map,texture=a.texture,
                            protected=a.protected,signature=a.signature,avg=a.avg,
                            low1=a.low1,low01=a.low01,hitch_min=a.hitch_min,
                            count=a.count,seconds=a.seconds}
                    end
                    out.mission_archive[key]=list
                end
            end
        end
        if j.stage<=#export_stages then return nil end
        export_job=nil
        return j.result
    end
    local function uncertainty(s,field)
        if not s or s.n<2 then return math.huge end
        local m2=s["m2_"..field] or 0
        return 1.96*sqrt(max(0,m2/(s.n-1))/s.n)
    end
    local function quality_score(signature,texture)
        -- An explicitly documented *heuristic*, not a universal visual ranking.
        local components=read_pair(signature)
        local groups={ambient_occlusion_quality=2.5,volumetric_fog_quality=2.5,
            light_quality=3.5,gi_quality=3,ssr_quality=1.8,
            lod_object_multiplier=1.8,lod_scatter_density=1.5}
        local levels={off=0,low=1,medium=2,high=3,extreme=4}
        local total=0
        for id,weight in pairs(groups) do
            local value=components["master_render_settings."..id]
                or components["render_settings."..id]
            if value then total=total+(tonumber(value) or levels[value] or 0)*weight end
        end
        total=total+(({low=0,medium=3,high=6})[texture or ""] or 0)
        return total
    end
    local function safe(s,strict)
        if not s or s.n<(strict and 3 or 2) then return false end
        local avg_margin=uncertainty(s,"avg")
        local low_margin=uncertainty(s,"low01")
        return s.avg>60+(strict and avg_margin or 0)
            and s.low01>=30+(strict and low_margin or 0)
            and (s.low1 or 0)>=48
    end
    function M:measured_pair(texture,id,remaining,protected)
        if not loaded then return nil end
        local key=joined("CAMERA_SWEEP_PAIR_ABBA_V2",texture,id,remaining,protected)
        return models.pair[key]
    end
    function M:predict(map,texture,protected,signature,changes)
        if not loaded or type(changes)~="table" or #changes==0 then return nil end
        local change_bits={}
        local function legacy_value(v)
            if type(v)=="number" then return fmt("%.4g",v) end
            return sanitize(v)
        end
        for i=1,#changes do
            local ch=changes[i]
            change_bits[#change_bits+1]=ch.id..":"..legacy_value(ch.old)..">"..legacy_value(ch.new)
        end
        local key=joined(map,texture,protected,table.concat(change_bits,"+"))
        -- Mission models can be used for screening only with exact renderer
        -- conditions; portable Meat Grinder numbers never pass as mission proof.
        local fullsignature=signature or ""
        local minus={}
        for i=1,#changes do minus[changes[i].id]=true end
        local rest={}
        for piece in (fullsignature..";"):gmatch("(.-);") do
            local k=piece:match("^(.-)=")
            local id=k and k:match("%.([^%.]+)$")
            if piece~="" and not minus[id] then rest[#rest+1]=piece end
        end
        local exact=key.."|"..table.concat(rest,";")
        local d=models.cost[exact]
        if d and d.n>=2 then return d.avg,"MISSION_OBSERVATION",d.n end
        if #changes==1 then
            local ch=changes[1]
            local calrest={}
            for piece in (fullsignature..";"):gmatch("(.-);") do
                if piece~="" and not piece:find("master_render_settings.graphics_quality=",1,true)
                        and not piece:find("."..ch.id.."=",1,true) then
                    calrest[#calrest+1]=piece
                end
            end
            local k=calkey("CAMERA_SWEEP_SNAKE_V2",texture,ch.id,
                ch.old,ch.new,table.concat(calrest,";"),protected)
            local m=models.cal[k]
            if m and m.n>0 then return m.mean,"MG_SCREENING_ONLY",m.n end
        elseif #changes==2 then
            local id=changes[1].id..":"..sanitize(changes[1].old)..">"..sanitize(changes[1].new)
                .."+"..changes[2].id..":"..sanitize(changes[2].old)..">"..sanitize(changes[2].new)
            local excluded={}
            excluded[changes[1].id]=true;excluded[changes[2].id]=true
            local rem={}
            for piece in (fullsignature..";"):gmatch("(.-);") do
                local field=piece:match("^(.-)=")
                local name=field and field:match("%.([^%.]+)$")
                if piece~="" and not excluded[name]
                        and not piece:find("master_render_settings.graphics_quality=",1,true) then
                    rem[#rem+1]=piece
                end
            end
            local rest=table.concat(rem,";")
            local m=models.pair[joined("CAMERA_SWEEP_PAIR_ABBA_V2",texture,id,
                rest,protected)]
            if not m then
                local opposite=changes[2].id..":"..sanitize(changes[2].old)..">"
                    ..sanitize(changes[2].new).."+"..changes[1].id..":" 
                    ..sanitize(changes[1].old)..">"..sanitize(changes[1].new)
                m=models.pair[joined("CAMERA_SWEEP_PAIR_ABBA_V2",texture,opposite,
                    rest,protected)]
            end
            if m and m.n>0 then return m.mean,"MG_PAIR_SCREENING_ONLY",m.n end
        end
        return nil
    end
    function M:rank(map,protected)
        local candidates={}
        for _,v in pairs(models.profile) do
            if v.map==map and v.protected==protected and v.n>=2 then
                local q=quality_score(v.signature,v.texture)
                local confidence=uncertainty(v,"low01")
                local lower=v.low01-confidence
                local qualifies=safe(v,true)
                local score=q*1.5+v.avg*0.12+v.low1*0.06+lower*0.15-v.hitch*0.4
                candidates[#candidates+1]={model=v,quality=q,score=score,
                    eligible=qualifies,uncertainty=confidence}
            end
        end
        -- Exact Pareto over very large histories can stall UI. Ranking is
        -- manual/Hub-only, and candidate screening is capped deterministically.
        if #candidates>128 then
            table.sort(candidates,function(a,b)
                if a.eligible~=b.eligible then return a.eligible end
                return a.score>b.score
            end)
            for i=#candidates,129,-1 do candidates[i]=nil end
        end
        for i=1,#candidates do
            local a=candidates[i]
            a.dominated=false
            for j=1,#candidates do
                local b=candidates[j]
                if i~=j and b.eligible and a.eligible
                        and b.quality>=a.quality and b.model.avg>=a.model.avg
                        and b.model.low01>=a.model.low01 and b.model.hitch<=a.model.hitch
                        and (b.quality>a.quality or b.model.avg>a.model.avg
                            or b.model.low01>a.model.low01 or b.model.hitch<a.model.hitch) then
                    a.dominated=true;break
                end
            end
        end
        table.sort(candidates,function(a,b)
            if a.eligible~=b.eligible then return a.eligible end
            if a.dominated~=b.dominated then return not a.dominated end
            if a.score~=b.score then return a.score>b.score end
            return a.model.signature<b.model.signature
        end)
        return candidates
    end
    function M:top_profiles(map,protected)
        local picks={quality=nil,balanced=nil,performance=nil}
        for _,v in pairs(models.profile) do
            if v.map==map and v.protected==protected and safe(v,true) then
                local q=quality_score(v.signature,v.texture)
                local ci=uncertainty(v,"low01")
                local scores={quality=q+v.avg*.025,
                    balanced=q*.8+v.avg*.16+(v.low01-ci)*.10-v.hitch*.3,
                    performance=v.avg*.48+(v.low01-ci)*.45-v.hitch*.8}
                for k,score in pairs(scores) do
                    if not picks[k] or score>picks[k].score then
                        picks[k]={model=v,score=score,quality=q,
                            floor_confidence=ci,confirmed=true}
                    end
                end
            end
        end
        return picks
    end
    -- One-shot Hub recommendation worker. 64 profiles per idle tick at most,
    -- never on a mission frame and never as part of benchmark sampling.
    function M:begin_selection(map,protected)
        if not loaded or not map or not protected then return false end
        selection_result=nil
        selection_job={map=map,protected=protected,cursor=nil,stage="global",
            winners={quality=nil,balanced=nil,performance=nil},count=0,
            texture_groups={}}
        return true
    end
    function M:pump_selection(limit)
        local j=selection_job
        if not j then return false,nil end
        local cap=max(1,min(96,math.floor(tonumber(limit) or 48)))
        for i=1,cap do
            if j.stage=="textures" then
                local key,value=next(models.texture,j.cursor)
                if not key then
                    selection_result={map=j.map,protected=j.protected,
                        picks=j.winners,profiles_checked=j.count,
                        texture_result=self:recommend_textures(j.texture_groups)}
                    selection_job=nil
                    return true,selection_result
                end
                j.cursor=key
                local group=j.texture_groups[value.key]
                if not group then group={};j.texture_groups[value.key]=group end
                group[value.texture]=value
            else
                local key,value=next(models.global,j.cursor)
                if not key then
                    j.stage="textures";j.cursor=nil
                    -- Global rankings are ready; textures run on later ticks.
                    break
                end
                j.cursor=key
                j.count=j.count+1
                if value.protected==j.protected then
                    local result=global_macro(value)
                    if result.eligible then
                        local q=quality_score(result.signature,result.texture)
                        local scores={quality=q+result.avg*.025,
                            balanced=q*.8+result.avg*.16+result.low01_worst*.10
                                -result.hitch*.3,
                            performance=result.avg*.48+result.low01_worst*.45
                                -result.hitch*.8}
                        for kind,score in pairs(scores) do
                            if not j.winners[kind] or score>j.winners[kind].score then
                                j.winners[kind]={model=result,score=score,quality=q,
                                    floor_confidence=result.low01_worst,
                                    confirmed=true,contexts=result.contexts}
                            end
                        end
                    end
                end
            end
        end
        return false,nil
    end
    function M:selection_busy() return selection_job~=nil end
    function M:recommend_textures(known_groups)
        local groups=known_groups or {}
        if not known_groups then
            for _,t in pairs(models.texture) do
                local group=groups[t.key]
                if not group then group={};groups[t.key]=group end
                group[t.texture]=t
            end
        end
        local totals={low={n=0,maps={}},medium={n=0,maps={}},high={n=0,maps={}}}
        local paired_map_set={}
        for _,tiers in pairs(groups) do
            local eligible={}
            for level,t in pairs(tiers) do
                if t.n>=3 then eligible[#eligible+1]=level end
            end
            if #eligible>=2 then
                paired_map_set[tiers[eligible[1]].map]=true
                for _,level in ipairs(eligible) do
                    local t=tiers[level]
                    local z=totals[level]
                    z.n=z.n+t.n
                    z.maps[#z.maps+1]=t
                end
            end
        end
        local paired_maps=0
        for _ in pairs(paired_map_set) do paired_maps=paired_maps+1 end
        local ranked={}
        for level,z in pairs(totals) do
            if #z.maps>0 then
                local sum,weight,lower,passed,max_vram_ratio=0,0,0,true,0
                for _,t in ipairs(z.maps) do
                    -- Each map has equal weight: repeating an easy map cannot
                    -- drown out rare, demanding missions.
                    local ci=uncertainty(t,"low01")
                    local avgci=uncertainty(t,"avg")
                    local sc=t.avg*0.1+(t.low01-ci)*0.25-t.hitch*0.4
                    sum=sum+sc;lower=lower+(t.low01-ci)
                    max_vram_ratio=max(max_vram_ratio,t.vram_max or 0)
                    passed=passed and t.avg-avgci>60 and t.low01-ci>=30
                        and ((t.vram_n or 0)==0 or (t.vram_max or 0)<0.90)
                    weight=weight+1
                end
                local quality=({low=0,medium=3,high=6})[level]
                ranked[#ranked+1]={level=level,maps=weight,samples=z.n,
                    eligible=passed,score=quality*2+sum/weight,
                    conservative_low01=lower/weight,
                    max_vram_ratio=max_vram_ratio}
            end
        end
        table.sort(ranked,function(a,b)
            if a.eligible~=b.eligible then return a.eligible end
            return a.score>b.score
        end)
        local answer=ranked[1]
        local verified=paired_maps>=2 and answer and answer.maps>=2 and answer.eligible
        local verdict=not answer and "INSUFFICIENT_MATCHED_TIERS"
            or (verified and "RECOMMENDED_MANUAL_RESTART"
                or "PRELIMINARY_OBSERVATIONAL_ONLY")
        return {best=answer,ranked=ranked,paired_maps=paired_maps,
            verified=verified,verdict=verdict}
    end
    function M:report(emit,contextmap,protected)
        if not loaded then
            emit("MODEL_STATUS","IMPORT_IN_PROGRESS","rows="..imported)
            return nil
        end
        local status=self:status()
        emit("MODEL_STATUS","READY","generation="..status.generation,
            "journal_bytes="..status.offset,"imported="..status.imported,
            "profiles="..status.keys.profile,"calibrations="..status.keys.cal,
            "pairs="..status.keys.pair,"costs="..status.keys.cost)
        if status.model_error then emit("MODEL_WARNING",status.model_error) end
        -- Overall assessment is not restricted to one map/difficulty.
        local overall=self:general_rank(protected)
        for i=1,min(5,#overall) do
            local v=overall[i]
            emit("MODEL_GENERAL_V35",i,v.texture,v.protected,
                "n="..v.n,"contexts="..v.contexts,
                "avg_macro="..fmt("%.3f",v.avg),
                "low01_macro="..fmt("%.3f",v.low01),
                "low01_worst="..fmt("%.3f",v.low01_worst),
                "recent_avg="..fmt("%.3f",v.recent_avg),
                v.eligible and "MULTI_CONTEXT_CONFIRMED" or "PRELIMINARY",
                v.signature)
        end
        if contextmap and protected then
            local picks=self:top_profiles(contextmap,protected)
            for _,kind in ipairs({"quality","balanced","performance"}) do
                local p=picks[kind]
                if p then
                    emit("MODEL_RECOMMENDED_PROFILE_V26",kind,
                        p.model.map,p.model.texture,p.model.signature,
                        "n="..p.model.n,"avg="..fmt("%.3f",p.model.avg),
                        "low01="..fmt("%.3f",p.model.low01),
                        "LOWER_CONFIDENCE_BOUND_CHECKED")
                end
            end
            local ranked=self:rank(contextmap,protected)
            local upto=min(5,#ranked)
            for i=1,upto do
                local x=ranked[i];local a=x.model
                emit("MODEL_CONFIG_RANK",i,a.map,a.texture,a.signature,
                    a.n,fmt("%.3f",a.avg),fmt("%.3f",a.low1),
                    fmt("%.3f",a.low01),fmt("%.3f",a.hitch),
                    fmt("%.3f",x.quality),fmt("%.3f",x.score),
                    x.eligible and "FLOORS_WITH_CONFIDENCE" or "UNCERTAIN_OR_BELOW_FLOORS",
                    x.dominated and "DOMINATED" or "PARETO_CANDIDATE")
            end
        end
        local limit=0
        for key,b in pairs(models.bridge) do
            if limit<80 then
                emit("MODEL_MG_MISSION_BRIDGE",key,"n="..b.n,
                    "mg_mean_delta="..fmt("%.4f",b.mg),
                    "mission_mean_delta="..fmt("%.4f",b.mission),
                    "observed_gap="..fmt("%.4f",b.mission-b.mg),
                    "OBSERVATIONAL_NOT_CAUSAL")
                limit=limit+1
            end
        end
        local short_count,scene_count=0,0
        for _ in pairs(models.short) do short_count=short_count+1 end
        for _ in pairs(models.scene) do scene_count=scene_count+1 end
        emit("MODEL_OBSERVATIONAL_V26","short_profiles="..short_count,
            "frametime_scene_profiles="..scene_count,
            "NO_COMBAT_CLASSIFICATION_WITHOUT_NATIVE_API",
            "NO_AUTO_DECISIONS_FROM_SHORT_MISSIONS")
        local recommendation=self:recommend_textures()
        emit("MODEL_TEXTURE_RECOMMENDATION",recommendation.best and recommendation.best.level or "N/A",
            recommendation.verdict,"matched_groups="..recommendation.paired_maps,
            "MANUAL_CHANGE_AND_RESTART_ONLY","OBSERVATIONAL_NOT_CAUSAL")
        for i=1,#recommendation.ranked do
            local r=recommendation.ranked[i]
            emit("MODEL_TEXTURE_EVIDENCE",r.level,"maps="..r.maps,
                "samples="..r.samples,"score="..fmt("%.4f",r.score),
                "lower_0.1pct="..fmt("%.3f",r.conservative_low01),
                "max_vram_budget_ratio="..sanitize(r.max_vram_ratio),
                r.eligible and "PASS" or "LOW_OR_UNCERTAIN")
        end
        return recommendation
    end
    return M
end
