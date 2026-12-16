-- Evidence provenance for actions, abilities and defenses.
-- A pending ranged shot is UNKNOWN on timeout, NOT a miss; a client action
-- confirmation is NOT automatically a verified server damage event.
local M={}
local function finite(v)
    v=tonumber(v)
    return v and v==v and v~=math.huge and v~=-math.huge and v or nil
end
-- Execution ACK is never a damage/contact outcome for another action class.
local evidence_by_kind={
    ranged={native_attack_report=true},
    melee={native_attack_report=true,local_sweep_no_contact=true,local_sweep_contact=true},
    ability={native_ability_start=true,native_attack_report=true},
    defense={native_block_ack=true,native_dodge_ack=true},
    block={native_block_ack=true},dodge={native_dodge_ack=true}}
function M.new(opts)
    opts=opts or {}
    local now=opts.now or function()return 0 end
    local pending={};local seq=0
    local earliest_expire=math.huge
    local newest_created=-math.huge
    local stat={requested=0,confirmed=0,failed=0,unknown=0,dropped=0,ambiguous=0,
        damage_reports=0,ability_ack=0,defense_ack=0,ack_only=0}
    local api={}
    local function rebuild_bounds()
        earliest_expire=math.huge
        newest_created=-math.huge
        for i=1,#pending do
            local p=pending[i]
            if p.expire<earliest_expire then earliest_expire=p.expire end
            if p.created>newest_created then newest_created=p.created end
        end
    end
    local function prune(t)
        -- A monotonic clock before the earliest expiry needs no table scan.
        -- Clock rewind still forces the full scan and UNKNOWN classification.
        if #pending==0 or (t>=newest_created and t<earliest_expire) then return end
        for i=#pending,1,-1 do
            if t<pending[i].created or t>=pending[i].expire then
                stat.unknown=stat.unknown+1
                table.remove(pending,i)
            end
        end
        rebuild_bounds()
    end
    function api:request(kind,owner,target,context,ttl)
        local t=finite(now());if not t then return false end
        prune(t)
        if type(kind)~='string' or not owner then return nil end
        local snapshot={}
        for k,v in pairs(type(context)=='table' and context or {}) do snapshot[k]=v end
        if #pending>=48 then
            table.remove(pending,1)
            stat.dropped=stat.dropped+1
            rebuild_bounds()
        end
        seq=seq+1
        local expires=t+math.max(0.05,math.min(3,finite(ttl) or 1.0))
        pending[#pending+1]={id=seq,kind=kind,owner=owner,target=target,
            context=snapshot,created=t,expire=expires}
        if expires<earliest_expire then earliest_expire=expires end
        if t>newest_created then newest_created=t end
        stat.requested=stat.requested+1
        return seq
    end
    function api:resolve(kind,owner,target,outcome,evidence,action,request_id)
        local t=finite(now());if not t then return false end;prune(t)
        if outcome~=true and outcome~=false then return false end
        local allowed=evidence_by_kind[kind]
        if not allowed or not allowed[evidence] then return false end
        if evidence=='local_sweep_no_contact' and outcome~=false then return false end
        if evidence=='local_sweep_contact' and outcome~=true then return false end
        local acknowledgement=evidence=='native_ability_start' or evidence=='native_block_ack'
            or evidence=='native_dodge_ack'
        -- Reports have no shot/transaction ID. Two candidates for the same
        -- target cannot be disambiguated by whichever was enqueued last.
        -- Preserve both as UNKNOWN until timeout rather than train a false hit.
        local match,match_count=nil,0
        for i=#pending,1,-1 do
            local p=pending[i]
            local target_matches=(p.target==target)
            if evidence=='native_attack_report' and target==nil then target_matches=false end
            if p.kind==kind and p.owner==owner and target_matches
                and (request_id==nil or p.id==request_id)
                and (not action or (p.context and p.context.action==action)) then
                match=i
                match_count=match_count+1
                if match_count>1 then break end
            end
        end
        if match_count>1 then
            stat.ambiguous=stat.ambiguous+1
            return false
        end
        if match then
            local p=pending[match]
            if acknowledgement then
                if p.ack_evidence==evidence then
                    return false,nil,'ACK_DUPLICATE'
                end
                -- Acknowledgement is a native START, never an outcome. Only a
                -- distinct result-evidence event may settle the transaction.
                p.acknowledged=true
                p.ack_evidence=evidence
                stat.ack_only=stat.ack_only+1
                if evidence=='native_ability_start' then stat.ability_ack=stat.ability_ack+1
                else stat.defense_ack=stat.defense_ack+1 end
                return false,nil,'ACK_ONLY'
            end
            table.remove(pending,match)
            rebuild_bounds()
                if outcome then stat.confirmed=stat.confirmed+1
                else stat.failed=stat.failed+1 end
                if evidence=='native_attack_report' then stat.damage_reports=stat.damage_reports+1 end
                if evidence=='native_ability_start' then stat.ability_ack=stat.ability_ack+1 end
                if evidence=='native_block_ack' or evidence=='native_dodge_ack' then stat.defense_ack=stat.defense_ack+1 end
                return true,p.context
        end
        return false
    end
    function api:abandon(kind,owner,target,all_matching)
        local t=finite(now());if not t then return false end
        prune(t)
        local count=0
        for i=#pending,1,-1 do
            local p=pending[i]
            -- A specified target may only abandon that SAME target. Previous
            -- wildcard matching also destroyed unrelated targetless actions.
            -- Callers cancelling a whole input owner epoch may explicitly
            -- request all_matching; UNKNOWN records no false HIT or MISS.
            if p.kind==kind and p.owner==owner and
                (target==nil or p.target==target) then
                table.remove(pending,i)
                stat.unknown=stat.unknown+1
                count=count+1
                if all_matching~=true then break end
            end
        end
        if count>0 then rebuild_bounds() end
        return count>0,count
    end
    function api:report(kind,outcome,evidence)
        -- Unmatched native observations are counts, not fabricated action pairs.
        if evidence=='native_attack_report' and outcome==true then stat.damage_reports=stat.damage_reports+1 end
    end
    function api:summary()
        local t=finite(now());if t then prune(t) end
        local s={}
        for k,v in pairs(stat) do s[k]=v end
        s.pending=#pending
        s.acknowledged_pending=0
        for _,p in ipairs(pending) do
            if p.acknowledged then s.acknowledged_pending=s.acknowledged_pending+1 end
        end
        return s
    end
    function api:reset()
        stat.unknown=stat.unknown+#pending
        pending={}
        earliest_expire=math.huge
        newest_created=-math.huge
    end
    return api
end
return M
