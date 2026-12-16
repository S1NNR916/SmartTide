-- HOTFIX17 Hub-only integration: bounded verified trial backups and mission receipts.
-- Factories are existing-mod libraries, never independent input/HUD mods.
local M={}
local function canonical(s)
    local out={}
    for field in tostring(s or ''):gmatch('[^;]+') do
        if not field:match('^master_render_settings%.graphics_quality=') and not field:match('^graphics_quality%.') then out[#out+1]=field end
    end
    table.sort(out);return table.concat(out,';')
end
M.canonical=canonical
local function value_text(v) return type(v)=='number' and string.format('%.4g',v) or tostring(v) end
local function serialise(fields) local out={};for k,v in pairs(fields) do out[#out+1]=k..'='..v end;table.sort(out);return table.concat(out,';') end
function M.mutators()
    local ok,value=pcall(function()
        local mgr=rawget(_G,'Managers');local m=mgr and mgr.state and mgr.state.mutator
        if not m or type(m.all_activated_mutators)~='function' then return nil end
        return m:all_activated_mutators()
    end)
    if not ok or type(value)~='table' then return 'unknown',false end
    local names={}
    for k,v in pairs(value) do
        if type(k)=='string' then names[#names+1]=k
        elseif type(v)=='string' then names[#names+1]=v
        elseif type(v)=='table' and type(v.name)=='string' then names[#names+1]=v.name
        else return 'unknown',false end
    end
    table.sort(names);return #names>0 and table.concat(names,',') or 'none',true
end
function M.new(d)
    local self={marks={},samples={}}
    local auto,ledger,store_api;local error_text;local rollback_requested=false
    function self:mark(id,kind,extra)
        if ledger then ledger:mark(id,kind,extra) else
            self.marks[#self.marks+1]={id,kind,extra};if #self.marks>256 then table.remove(self.marks,1) end
        end
    end
    function self:observe(s)
        local r={id=s.mission_token,signature=canonical(s.signature),group=tostring(s.map)..'|'..tostring(s.texture)..'|'..tostring(s.protected)..'|mutators='..tostring(s.mutators17),
            mutators_known=s.mutators_known17,qualified=s.qualified17,avg=s.avg,low1=s.low1,low01=s.low01,
            hitch_min=s.hitch_min,seconds=s.seconds,count=s.count}
        if auto then auto:observe(r) else self.samples[#self.samples+1]=r;if #self.samples>16 then table.remove(self.samples,1) end end
    end
    function self:snapshot()
        local sig=canonical(d.signature());local values={}
        for field in sig:gmatch('[^;]+') do local k,v=field:match('^([^=]+)=(.*)$');if k then values[k]=v end end
        return {signature=sig,protected=d.protected()..';texture='..tostring(d.read('master_render_settings','texture_quality')),values=values}
    end
    local function reserved(group,key)
        key=tostring(key):lower()
        return group~='render_settings' and group~='master_render_settings'
            or key:find('texture',1,true) or key:find('resolution',1,true) or key:find('dlss',1,true)
            or key:find('fsr',1,true) or key:find('xess',1,true) or key:find('upscal',1,true)
            or key:find('frame_gen',1,true) or key:find('ray_trac',1,true) or key:match('^rt_') or key:match('^rtx')
    end
    function self:candidate(direction,rows,attempted)
        local chosen,score;local snapshot=self:snapshot()
        for _,id in ipairs(d.ids) do
            if d.options.allowed[id] then
                local old,new=d.step(id,direction=='up')
                if new~=nil and not attempted[tostring(store_api.hash(snapshot.signature))..':'..#snapshot.signature..'|'..id..'>'..tostring(new)]
                    and d.native_choice(id,old) and d.native_choice(id,new) and d.preserves(id,old,new) then
                    local fields={};for k,v in pairs(snapshot.values) do fields[k]=v end
                    local valid=true;local cfg=d.catalog[id];local t=d.native_choice(id,new)
                    if cfg.numeric then fields[cfg.group..'.'..id]=value_text(new)
                    else
                        local before,after
                        for _,o in ipairs(t.options) do if o.id==old then before=o.values elseif o.id==new then after=o.values end end
                        if type(before)~='table' or type(after)~='table' then valid=false else
                            for group,vals in pairs(after) do
                                for key,value in pairs(vals) do
                                    local prior=before[group] and before[group][key]
                                    -- Native option must be reversible: no custom overridden sub-setting.
                                    if reserved(group,key) or prior==nil or type(value)=='table'
                                        or d.read(group,key)~=prior then valid=false end
                                    fields[group..'.'..key]=value_text(value)
                                end
                            end
                            for group,vals in pairs(before) do for key in pairs(vals) do
                                if not after[group] or after[group][key]==nil then valid=false end
                            end end
                        end
                        fields[cfg.group..'.'..id]=value_text(new)
                    end
                    local expected=serialise(fields)
                    if valid and expected~=snapshot.signature then
                        -- Selection uses known calibrated cost where available, not a claimed causal gain.
                        local weight=tonumber(cfg.weight) or 1
                        local candidate_score=direction=='up' and weight or 1/weight
                        if d.estimate then
                            local ok,p=pcall(d.estimate,rows[1],{changes={{id=id,old=old,new=new}}})
                            if ok and type(p)=='number' then
                                candidate_score=direction=='down' and p/weight or weight
                            end
                        end
                        if not chosen or candidate_score>score then
                            chosen={id=id,old=old,new=new,expected_signature=expected,expected_protected=snapshot.protected}
                            score=candidate_score
                        end
                    end
                end
            end
        end
        return chosen
    end
    function self:tick(io_api,path,model,quiet,allow_auto)
        if not quiet then return false end
        if not auto then
            if not io_api or not path then error_text='journal path unavailable';return false end
            local ok,err=pcall(function()
                store_api=d.load('SmartGraphicsStore')
                local factory=d.load('SmartGraphicsAuto');local receipt=d.load('SmartGraphicsDurability')
                local prefix=path:gsub('%.tsv$','')
                auto=factory.new({store=store_api.new(io_api,prefix..'_auto17'),snapshot=function() return self:snapshot() end,
                    apply=d.apply,candidate=function(...) return self:candidate(...) end,event=d.event})
                ledger=receipt.new(store_api.new(io_api,prefix..'_durability17'))
                for _,e in ipairs(self.marks) do ledger:mark(e[1],e[2],e[3]) end;self.marks={}
                for _,s in ipairs(self.samples) do auto:observe(s) end;self.samples={}
            end)
            if not ok then auto=nil;ledger=nil;error_text=tostring(err);return false end
        end
        ledger:tick(model,true)
        if rollback_requested then auto:request_rollback();rollback_requested=false end
        auto:tick(d.options,true,allow_auto==true)
        return true
    end
    function self:request_rollback() rollback_requested=true;return 'AUTO17: rollback requested; applied only in quiet Hub after conflict checks.' end
    function self:report()
        return {auto=auto and auto:status() or {decision='not loaded; Hub required',error=error_text},
            durability=ledger and ledger:status() or {pending_events=#self.marks},
            scope='one reversible native option; no textures/resolution/upscaling/frame generation; observational mission evaluation'}
    end
    return self
end
return M
