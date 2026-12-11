-- HOTFIX17: measured use of learning, separated from predicted benefit and outcomes.
-- Passive bounded counters; DMF remains the owner of persistent combat learning.
local M={VERSION=1}
local FEATURES={'SmartAiming','SmartDefense','SmartMelee','SmartAbilities','SmartPetCommander','SmartSupport'}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<1e12 end
local function clone(t) local o={};for k,v in pairs(t or {}) do if type(v)=='table' then o[k]=clone(v) else o[k]=v end end;return o end
local function token(v) return tostring(v or 'unknown'):gsub('[^%w_.%-]','_'):sub(1,96) end
function M.new(owner,opts)
    opts=opts or {};local clock=opts.now or function()
        local t=Managers and Managers.time
        if t and type(t.time)=='function' then local ok,v=pcall(t.time,t,'main');if ok and finite(v) then return v end end
        return 0
    end
    local key='SmartLearningImpact_Evidence45'
    local db={schema=1,mission_serial=0,lifetime={},last_mission={},coverage={}}
    local ok,saved=pcall(owner.get,owner,key)
    if ok and type(saved)=='table' and saved.schema==1 then
        db.mission_serial=math.max(0,math.min(1e9,tonumber(saved.mission_serial) or 0))
        if type(saved.last_mission)=='table' and type(saved.last_mission.counters)=='table' then
            db.last_mission={id=tostring(saved.last_mission.id),counters={}}
            for _,f in ipairs(FEATURES) do
                local c=saved.last_mission.counters[f];local out={};local n=0
                if type(c)=='table' then for k,v in pairs(c) do
                    if n<128 and type(k)=='string' and #k<=96 and finite(v) then out[k]=v;n=n+1 end
                end end
                db.last_mission.counters[f]=out
            end
        end
        for _,feature in ipairs(FEATURES) do
            db.lifetime[feature]={}
            local values=type(saved.lifetime)=='table' and saved.lifetime[feature]
            local n=0
            if type(values)=='table' then for label,value in pairs(values) do
                if n<128 and type(label)=='string' and #label<=96 and finite(value) then
                    db.lifetime[feature][label]=math.max(-1e10,math.min(1e10,value));n=n+1
                end
            end end
        end
    end
    local api={};local dirty=false;local last_save=-1e9
    local live={};local active=false;local recent={};local ticket_serial=0;local tickets={};local seen={}
    local function add(feature,label,value)
        value=value or 1
        if not finite(value) then return end
        db.lifetime[feature]=db.lifetime[feature] or {};live[feature]=live[feature] or {}
        db.lifetime[feature][label]=math.max(-1e10,math.min(1e10,(db.lifetime[feature][label] or 0)+value))
        live[feature][label]=(live[feature][label] or 0)+value;dirty=true
    end
    api.note=add
    local function summarize_ticket(p,label,evidence,values)
        add(p.feature,'outcome_'..token(label));if p.changed then add(p.feature,'changed_outcome_'..token(label)) end
        if evidence then add(p.feature,'evidence_'..token(evidence)) end
        if values and finite(values.damage) then add(p.feature,'observed_damage',values.damage) end
    end
    function api.resolve(id,label,evidence,values)
        local p=id and tickets[id]
        if not p then return false end
        tickets[id]=nil;summarize_ticket(p,label,evidence,values);return true
    end
    function api.tick(force)
        local t=clock()
        for id,p in pairs(tickets) do
            if force or t>p.expires then api.resolve(id,'unknown','no-attributable-result') end
        end
    end
    function api.compare(feature,identity,before,after,meta)
        meta=meta or {};api.tick(false)
        if meta.sampled==false then add(feature,'comparison_unavailable');return nil end
        local k=feature..'|'..tostring(identity)..'|'..tostring(before)..'|'..tostring(after)
        local t=clock();local prior=seen[k]
        if not meta.native and prior and t-prior.t<1 then return prior.id end
        local n=0;for _ in pairs(seen) do n=n+1 end;if n>=128 then seen={} end
        add(feature,meta.native and 'native_executions_compared' or 'selection_comparisons')
        local changed=tostring(before)~=tostring(after)
        if meta.applied then add(feature,'correction_applied') end
        if changed then
            add(feature,meta.native and 'changed_native_executions' or 'changed_selections')
            if before=='head' and after~='head' then add(feature,'head_to_body')
            elseif before~='head' and after=='head' then add(feature,'body_to_head') end
        end
        if finite(meta.lead_ms) then add(feature,'lead_ms_sum',meta.lead_ms);add(feature,'lead_samples') end
        if finite(meta.before_ttk) and finite(meta.after_ttk) then
            add(feature,'predicted_ttk_comparisons');add(feature,'predicted_ttk_before_sum',meta.before_ttk)
            add(feature,'predicted_ttk_after_sum',meta.after_ttk);add(feature,'predicted_ttk_delta_sum',meta.before_ttk-meta.after_ttk)
        end
        if meta.comparable_pool then add(feature,'comparison_'..token(meta.comparable_pool)) end
        local id
        if meta.await_outcome then
            local count=0;for _ in pairs(tickets) do count=count+1 end
            if count>=128 then local oldest=next(tickets);api.resolve(oldest,'unknown','ticket-cap') end
            ticket_serial=ticket_serial+1;id=ticket_serial
            tickets[id]={feature=feature,changed=changed,expires=t+math.min(15,math.max(.1,meta.ttl or 2))}
        end
        seen[k]={t=t,id=id}
        return id
    end
    function api.mission_begin()
        if active then return end
        api.tick(true);live={};seen={};db.mission_serial=db.mission_serial+1;active=true;dirty=true
    end
    function api.mission_end()
        if not active then return end
        api.tick(true);active=false
        db.last_mission={id=tostring(db.mission_serial),counters=clone(live)}
        recent[tostring(db.mission_serial)]=clone(db.last_mission)
        local ids={};for id in pairs(recent) do ids[#ids+1]=tonumber(id) end;table.sort(ids)
        while #ids>4 do recent[tostring(table.remove(ids,1))]=nil end
        dirty=true
    end
    function api.flush(force)
        if not dirty or not force and clock()-last_save<20 then return false end
        local valid,result=pcall(owner.set,owner,key,db,false);valid=valid and result~=false
        if valid then dirty=false;last_save=clock() end;return valid
    end
    function api.export()
        return {schema=1,scope='decisions-with-vs-without-learning; outcomes-not-causal-improvement',
            lifetime=clone(db.lifetime),last_mission=clone(db.last_mission),recent_missions=clone(recent),
            current_mission=active and {id=tostring(db.mission_serial),counters=clone(live)} or nil,
            dirty=dirty,coverage={
                SmartAiming='same verified zones; base prior vs calibrated probability; native-shot attribution',
                SmartDefense='applied learned block lead; native block/hurt; no inferred successful dodge',
                SmartMelee='sampled <=1/s; same cached native projections; unknown if shadow lacks a projection',
                SmartAbilities='ranking among allowed candidates; execution reliability is not tactical success',
                SmartPetCommander='target ranking; actual sent order/replicated ACK/damage; no claimed skill-learning policy',
                SmartSupport='bounded lockout margin usage; no invented clinical/tactical outcome'}}
    end
    return api
end
return M
