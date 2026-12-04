-- 4.5.47. Automatic input ledger, not an ability cooldown override.
-- Each injection waits for native action/charge evidence; elapsed time alone
-- is never permission to retransmit an unconfirmed press into the same fight.
local M={ACK_TIMEOUT=1.5,MIN_GAP=1.25,ROUTINE_SETTLE=3.0}
local DISCHARGE_RADIUS = { 6, 9, 12 }

-- Native ActionCrypticDischarge uses the paid charges for resource accounting
-- and the keyword-adjusted count for the explosion and talent effects.
function M.effect_forecast(unit, emitter, spend)
    local buff = ScriptUnit.has_extension(unit, "buff_system")
    local count = buff and buff:has_keyword("cryptic_discharge_ability_always_full_charges_bonus") and 3 or spend
    return emitter and DISCHARGE_RADIUS[3] or DISCHARGE_RADIUS[count] or DISCHARGE_RADIUS[1]
end

function M.new(note)
    local self={serial=0,pending=nil,last=nil,note=note or function() end}
    function self:reset()
        self.pending=nil;self.last=nil;self.serial=0
    end
    function self:ack(now,source)
        local p=self.pending
        if p then
            p.acked=true;p.ack_t=now;p.ack_source=source
            self.note('ACK',p,source or 'native-action')
            self.last=p;self.pending=nil
        else
            local previous=self.last
            if previous and previous.acked and previous.ack_source=='observed-charge-decrease'
                and now-(previous.ack_t or 0)<=0.5 then
                previous.ack_source=source
                self.note('ACK_CORROBORATED',previous,source or 'native-action');return
            end
            -- A real F remains completely player-owned. It only postpones another AUTO F.
            self.last={t=now,id=0,token={kind='manual',reason='native-without-auto-ticket'}}
            self.note('NATIVE_WITHOUT_TICKET',self.last,source or 'native-action')
        end
    end
    function self:observe(now,charges,context_valid)
        local p=self.pending
        if not p then return end
        if type(charges)=='number' and charges<p.before then
            self:ack(now,'observed-charge-decrease');return
        end
        if now-p.t>=M.ACK_TIMEOUT then
            if not p.warned then
                p.warned=true;self.note('UNCONFIRMED',p,'await-new-state; no-timer-only-retry')
            end
            if context_valid==false then
                self.note('CANCEL',p,'request-cause-no-longer-active')
                self.pending=nil
            end
        end
    end
    function self:allow(now,charges,token)
        self:observe(now,charges)
        if self.pending then return false,self.pending.warned and 'unconfirmed-await-state-change' or 'await-native-ack' end
        local last=self.last
        if last then
            if now-last.t<M.MIN_GAP then return false,'input-settle' end
            local old=last.token or {}
            if token and token.kind=='defense' and old.kind=='defense'
                and token.unit~=nil and token.unit==old.unit and token.episode==old.episode then
                return false,'same-disabler-attack-episode'
            end
            if (not token or token.kind~='defense') and now-last.t<M.ROUTINE_SETTLE then
                return false,'aoe-effect-settle'
            end
        end
        return true
    end
    function self:emitted(now,charges,token)
        assert(not self.pending,'duplicate automatic discharge ticket')
        self.serial=self.serial+1
        local p={id=self.serial,t=now,before=charges,token=token or {kind='routine',reason='unknown'}}
        self.pending=p;self.last=p
        self.note('INJECT',p,'local-input; acceptance-and-server-hits-not-yet-proven')
        return p.id
    end
    return self
end
return M
