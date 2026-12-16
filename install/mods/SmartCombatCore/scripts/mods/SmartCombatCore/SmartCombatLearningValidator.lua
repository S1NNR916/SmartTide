-- Evidence-gated optional policy validation. Never counts predicted damage as
-- actual damage, never modifies old learner data, isolates content revisions.
local M={}
local KEY='SmartCombatLearningValidation_Evidence45'
local function finite(n)
    n=tonumber(n)
    return n and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local function compact(s) return tostring(s or '?'):gsub('[^%w_.%-]','_'):sub(1,70) end
function M.new(owner,opts)
    opts=opts or {}
    local saved=owner and owner.get and owner:get(KEY) or nil
    local db=type(saved)=='table' and saved.schema==1 and saved or {schema=1,contexts={}}
    if type(db.contexts)~='table' then db.contexts={} end
    local revision=compact(opts.revision or rawget(_G,'LOCAL_CONTENT_REVISION') or 'unknown')
    local count=0
    for _ in pairs(db.contexts) do count=count+1 end
    local dirty=false
    local api={}
    local function key(k) return revision..'|'..compact(k) end
    function api:observe(context,variant,success,evidence)
        if success~=true and success~=false then return false end
        if evidence~='native_attack_report' and evidence~='local_sweep_no_contact'
            and evidence~='local_sweep_contact'
            and evidence~='native_block_ack' and evidence~='native_dodge_ack'
            and evidence~='native_ability_start' and evidence~='local_ranged_trace_zone_contact'
            and evidence~='local_ranged_trace_zone_miss' then return false end
        local scope=tostring(context or '')
        if scope:sub(1,4)=='aim:' and evidence~='native_attack_report'
            and evidence~='local_ranged_trace_zone_contact' and evidence~='local_ranged_trace_zone_miss' then return false end
        if scope:sub(1,6)=='melee:' and evidence~='native_attack_report'
            and evidence~='local_sweep_no_contact' and evidence~='local_sweep_contact' then return false end
        if scope:sub(1,4)~='aim:' and scope:sub(1,6)~='melee:' then return false end
        if (evidence=='local_sweep_no_contact' or evidence=='local_ranged_trace_zone_miss')
            and success~=false then return false end
        if (evidence=='local_sweep_contact' or evidence=='local_ranged_trace_zone_contact')
            and success~=true then return false end
        if variant~='candidate' and variant~='baseline' then return false end
        local k=key(context)
        local slot=db.contexts[k]
        if not slot then
            if count>=192 then
                local oldest,oldn
                for id,v in pairs(db.contexts) do
                    local n=finite(v.seq) or 0
                    if not oldn or n<oldn then oldest=id;oldn=n end
                end
                if oldest then db.contexts[oldest]=nil;count=count-1 end
            end
            slot={baseline={pass=0,fail=0},candidate={pass=0,fail=0},seq=0}
            db.contexts[k]=slot;count=count+1
        end
        local v=slot[variant]
        if type(v)~='table' then v={pass=0,fail=0};slot[variant]=v end
        v.pass=math.max(0,math.min(512,finite(v.pass) or 0))
        v.fail=math.max(0,math.min(512,finite(v.fail) or 0))
        slot.verified146=type(slot.verified146)=='table' and slot.verified146 or {}
        local fresh=slot.verified146[variant]
        if type(fresh)~='table' then fresh={pass=0,fail=0};slot.verified146[variant]=fresh end
        fresh.pass=math.max(0,math.min(512,finite(fresh.pass) or 0))
        fresh.fail=math.max(0,math.min(512,finite(fresh.fail) or 0))
        if fresh.pass+fresh.fail>=512 then fresh.pass=math.floor(fresh.pass/2);fresh.fail=math.floor(fresh.fail/2)end
        if success then fresh.pass=fresh.pass+1 else fresh.fail=fresh.fail+1 end
        if v.pass+v.fail>=512 then v.pass=math.floor(v.pass/2);v.fail=math.floor(v.fail/2) end
        if success then v.pass=v.pass+1 else v.fail=v.fail+1 end
        slot.seq=(finite(slot.seq) or 0)+1;dirty=true
        return true
    end
    function api:policy(context)
        local slot=db.contexts[key(context)]
        if not slot then return 1,'no-paired-evidence' end
        local cohort=slot.verified146
        if type(cohort)~='table' then return 1,'legacy-evidence-unverified' end
        local a,b=cohort.candidate or {},cohort.baseline or {}
        local ap,af=math.max(0,finite(a.pass) or 0),math.max(0,finite(a.fail) or 0)
        local bp,bf=math.max(0,finite(b.pass) or 0),math.max(0,finite(b.fail) or 0)
        local ac=ap+af
        local bc=bp+bf
        if ac<18 or bc<18 then return 1,'not-enough-paired-samples' end
        local pa=(ap+6)/(ac+12)
        local pb=(bp+6)/(bc+12)
        if pa+0.10<pb then return 0,'rollback-regression' end
        return 1,'paired-ok'
    end
    function api:flush(force)
        if not dirty or not force then return false end
        if not owner or type(owner.set)~='function' then return false end
        local ok,value=pcall(owner.set,owner,KEY,db,false)
        if ok and value~=false then dirty=false;return true end
        return false
    end
    function api:summary() return {schema=1,contexts=count,revision=revision,dirty=dirty} end
    function api:export_data() return db end
    return api
end
return M
