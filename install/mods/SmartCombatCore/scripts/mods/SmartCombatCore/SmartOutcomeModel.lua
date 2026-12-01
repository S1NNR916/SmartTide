-- HOTFIX22: bounded empirical corrections, never replacement game damage or input.
-- Complete native contact trials and nonlethal same-zone damage are separate models.
local M={SCHEMA=1,VERSION='1.0.0'}
local MAX_CONTEXTS,MAX_WEIGHT,MIN_SAMPLES,PER_MISSION=384,128,24,64
local function finite(x) return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function copy(t,d)
    if type(t)~='table' then return t end
    if (d or 0)>10 then return nil end
    local r={};for k,v in pairs(t) do if type(k)=='string' or type(k)=='number' then
        if type(v)=='table' then r[k]=copy(v,(d or 0)+1)
        elseif type(v)=='string' or type(v)=='boolean' or finite(v) then r[k]=v end
    end end;return r
end
local FIELDS={'n','sum','base_loss','shadow_loss','validation_n','serial','observations'}
local KINDS={melee_contact=true,melee_damage=true,ranged_damage=true}
function M.key(kind,ctx)
    if not KINDS[kind] or type(ctx)~='table' then return nil end
    local keys={};for k,v in pairs(ctx) do
        if type(k)~='string' or #k>40 or not (type(v)=='string' or type(v)=='boolean' or finite(v)) then return nil end
        if #tostring(v)>180 then return nil end;keys[#keys+1]=k
    end
    table.sort(keys);local out={kind}
    for _,k in ipairs(keys) do local v=tostring(ctx[k]);out[#out+1]=k..':'..#v..':'..v end
    local id=table.concat(out,'|');return #id<=1400 and id or nil
end
function M.new(owner,opts)
    opts=opts or {};local clock=opts.now or function() return 0 end
    local key='SmartOutcomeFeedback_Evidence45'
    local db={schema=1,serial=0,contexts={},totals={},features={}}
    local dirty,last_save,count=false,-20,0
    local live,seen,seen_order,mission_counts={}, {},{},{}
    local mission_id,active=nil,false
    local live_features,start_contexts,start_ready={},0,0
    local last_mission={};local initial={}
    local function add(k,n) n=n or 1;db.totals[k]=math.min(1e12,(db.totals[k] or 0)+n);live[k]=(live[k] or 0)+n;dirty=true end
    local ok,raw=pcall(function() return owner:get(key) end)
    if ok and type(raw)=='table' and raw.schema==1 then
        db.serial=finite(raw.serial) and clamp(raw.serial,0,1e10) or 0
        for k,v in pairs(type(raw.totals)=='table' and raw.totals or {}) do if type(k)=='string' and #k<100 and finite(v) then db.totals[k]=clamp(v,0,1e12) end end
        local entries={};for k,v in pairs(type(raw.contexts)=='table' and raw.contexts or {}) do
            if type(k)=='string' and #k<=1400 and type(v)=='table' and KINDS[v.kind] and
                finite(v.n) and v.n>=0 and v.n<=MAX_WEIGHT+1 and finite(v.sum) and v.sum>=0 and v.sum<=2*v.n then
                local valid=true;for _,f in ipairs(FIELDS) do if not finite(v[f]) or v[f]<0 or v[f]>1e12 then valid=false end end
                if valid then entries[#entries+1]={key=k,row=v} end
            end
        end
        table.sort(entries,function(a,b) return a.row.serial>b.row.serial end)
        for i=1,math.min(#entries,MAX_CONTEXTS) do local e=entries[i];db.contexts[e.key]={kind=e.row.kind};for _,f in ipairs(FIELDS) do db.contexts[e.key][f]=e.row[f] end;count=count+1 end
        for name,f in pairs(type(raw.features)=='table' and raw.features or {}) do
            if type(name)=='string' and #name<50 and type(f)=='table' then
                local t={};local n=0;for k,v in pairs(f) do if n<64 and type(k)=='string' and #k<100 and finite(v) then t[k]=clamp(v,0,1e12);n=n+1 end end
                db.features[name]=t
            end
        end
    end
    initial=copy(db.totals)
    local api={MIN_SAMPLES=MIN_SAMPLES}
    function api.note(k,n) if type(k)=='string' and #k<90 and (n==nil or finite(n) and n>=0) then add(k,n) end end
    function api.begin(id)
        active=true;mission_id=tostring(id);live={};live_features={};seen={};seen_order={};mission_counts={}
        start_contexts=count;start_ready=0;for _,r in pairs(db.contexts) do if r.n>=MIN_SAMPLES then start_ready=start_ready+1 end end
    end
    function api.finish()
        local ready=0;for _,r in pairs(db.contexts) do if r.n>=MIN_SAMPLES then ready=ready+1 end end
        last_mission={id=mission_id,counters=copy(live),existing_feature_evidence=copy(live_features),
            contexts_before=start_contexts,contexts_after=count,ready_before=start_ready,ready_after=ready}
        active=false;return copy(last_mission)
    end
    function api.active() return active end
    function api.feature(name,label)
        if not active or type(name)~='string' or #name>50 or type(label)~='string' or #label>90 then return end
        local f=db.features[name] or {};db.features[name]=f
        f[label]=math.min(1e12,(f[label] or 0)+1)
        live_features[name]=live_features[name] or {};local lf=live_features[name];lf[label]=(lf[label] or 0)+1
        add('feature_observations')
    end
    local function correction(s,prior,kind)
        if not s or s.n<MIN_SAMPLES then return prior,false,'insufficient_samples' end
        local confidence=clamp((s.n-MIN_SAMPLES+1)/96,0,1)
        local candidate
        if kind=='melee_contact' then
            local p=(32*prior+s.sum)/(32+s.n)
            candidate=clamp(prior+clamp(p-prior,-.12,.12)*confidence,.01,.995)
        else
            local factor=1+clamp((32+s.sum)/(32+s.n)-1,-.15,.15)*confidence
            candidate=prior*factor
        end
        local margin=kind=='melee_contact' and .01 or .005
        local veto=s.validation_n>=48 and s.shadow_loss/s.validation_n>s.base_loss/s.validation_n+margin
        return candidate,veto,veto and 'shadow_validation_veto' or 'bounded_empirical'
    end
    function api.estimate(kind,ctx,prior,apply)
        if not finite(prior) or prior<=0 or kind=='melee_contact' and prior>1 then return prior,{reason='invalid_prior',n=0} end
        local k=M.key(kind,ctx);local s=k and db.contexts[k]
        local candidate,veto,why=correction(s,prior,kind)
        local result=apply~=false and not veto and candidate or prior
        return result,{n=s and s.n or 0,candidate=candidate,base=prior,reason=why,validation_veto=veto,
            applied=result~=prior,base_loss=s and s.validation_n>0 and s.base_loss/s.validation_n or nil,
            shadow_loss=s and s.validation_n>0 and s.shadow_loss/s.validation_n or nil}
    end
    local function entry(kind,k)
        local s=db.contexts[k];if s then return s end
        if count>=MAX_CONTEXTS then
            local oldest,serial;for id,v in pairs(db.contexts) do if not serial or v.serial<serial then oldest=id;serial=v.serial end end
            if oldest then db.contexts[oldest]=nil;count=count-1;add('context_evictions') end
        end
        s={kind=kind};for _,f in ipairs(FIELDS) do s[f]=0 end
        db.contexts[k]=s;count=count+1;return s
    end
    function api.observe(kind,ctx,base,y,e)
        e=e or {};local k=M.key(kind,ctx)
        if not active or e.mission~=mission_id then add('rejected_scope');return false end
        if not k or not finite(base) or base<=0 or not finite(y) or y<0 then add('rejected_numeric');return false end
        if e.verified~=true or type(e.id)~='string' or #e.id>180 then add('rejected_certificate');return false end
        if kind=='melee_contact' then
            if e.proof~='native_complete_target_contact' or y~=0 and y~=1 or base>1 then add('rejected_contact_proof');return false end
        elseif e.proof~='unique_nonlethal_same_zone_report' or e.critical~=false or e.lethal~=false or e.same_zone~=true then
            add('rejected_damage_proof');return false
        end
        local token=kind..'|'..e.id
        if seen[token] then add('duplicate_samples');return false end
        seen[token]=true;seen_order[#seen_order+1]=token
        if #seen_order>2048 then seen[table.remove(seen_order,1)]=nil end
        if (mission_counts[k] or 0)>=PER_MISSION then add('mission_context_cap');return false end
        local normalized=kind=='melee_contact' and y or y/base
        if normalized>3 or kind~='melee_contact' and normalized<.1 then add('outlier_rejected');return false end
        local predicted=e.shadow
        if not finite(predicted) or predicted<0 then predicted=api.estimate(kind,ctx,base,true) end
        local base_unit=kind=='melee_contact' and base or 1
        local candidate_unit=kind=='melee_contact' and predicted or predicted/base
        local obs=kind=='melee_contact' and normalized or clamp(normalized,.5,1.5)
        local s=entry(kind,k)
        if s.n>=MAX_WEIGHT then
            for _,f in ipairs({'n','sum','base_loss','shadow_loss','validation_n'}) do s[f]=s[f]*.5 end
            add('bounded_forgetting')
        end
        s.n=s.n+1;s.sum=s.sum+obs;s.observations=s.observations+1
        s.base_loss=s.base_loss+(base_unit-obs)^2;s.shadow_loss=s.shadow_loss+(candidate_unit-obs)^2;s.validation_n=s.validation_n+1
        db.serial=db.serial+1;s.serial=db.serial
        mission_counts[k]=(mission_counts[k] or 0)+1
        add('accepted_'..kind);add('accepted_total');return true
    end
    function api.summary()
        local trained,veto=0,0
        for _,s in pairs(db.contexts) do if s.n>=MIN_SAMPLES then trained=trained+1;local _,v=correction(s,s.kind=='melee_contact' and .8 or 1,s.kind);if v then veto=veto+1 end end end
        local session={};for k,v in pairs(db.totals) do session[k]=math.max(0,v-(initial[k] or 0)) end
        return {schema=1,contexts=count,ready_contexts=trained,validation_veto_contexts=veto,min_samples=MIN_SAMPLES,
            totals=copy(db.totals),session=session,features=copy(db.features),dirty=dirty,
            current_mission=active and {id=mission_id,counters=copy(live)} or nil,last_mission=copy(last_mission),
            semantics='pre-outcome shadow error; observed associations, NOT a causal optimality or solo TTK claim'}
    end
    function api.export() local r=api.summary();r.model=copy(db);return r end
    function api.flush(force)
        if not dirty then return true end
        local t=clock();if not force and t>=last_save and t-last_save<20 then return false end
        local ok,result=pcall(owner.set,owner,key,copy(db),false)
        if ok and result~=false then dirty=false;last_save=t;return true end
        return false
    end
    return api
end
return M
