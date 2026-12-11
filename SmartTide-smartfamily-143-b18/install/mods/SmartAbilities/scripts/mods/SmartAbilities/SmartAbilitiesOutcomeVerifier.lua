-- Per-transaction evidence bridge. Native ability ACTION acknowledgement is
-- confirmed activation only; a charge/cooldown change is merely a proxy and
-- never credited as combat impact, damage, or tactical success.
local M={}
function M.new(outcomes)
    local stats={starts=0,native_activations=0,resource_only=0,unknown=0,completed=0,incomplete=0}
    local sequence=0
    local api={}
    function api:begin(tx)
        if not tx or tx._v46_evidence_started or tx._v46_evidence_finished35 then return end
        tx._v46_evidence_started=true
        sequence=sequence+1
        -- This is an outcome correlation key, never an input ownership claim.
        -- ACK_ONLY may remain pending while the next F/G transaction starts.
        tx._v46_owner='local:ability:'..tostring(sequence)
        stats.starts=stats.starts+1
        if outcomes then outcomes:request('ability',tx._v46_owner,tx.unit,{ability=tx.id},3) end
    end
    function api:finish(tx,out)
        if not tx or not tx._v46_evidence_started then return end
        tx._v46_evidence_started=nil
        tx._v46_evidence_finished35=true
        if out and out.completed==true then stats.completed=stats.completed+1
        else stats.incomplete=stats.incomplete+1 end
        if tx.action_observed==true then
            stats.native_activations=stats.native_activations+1
            if outcomes then outcomes:resolve('ability',tx._v46_owner,tx.unit,true,'native_ability_start') end
        else
            stats.unknown=stats.unknown+1
            if tx.resource_observed==true then stats.resource_only=stats.resource_only+1 end
            if outcomes then outcomes:abandon('ability',tx._v46_owner,tx.unit) end
        end
    end
    function api:summary()
        local c={}
        for k,v in pairs(stats) do c[k]=v end
        return c
    end
    return api
end
return M
