-- SmartPetCommander remains the only owner of companion requests.
local S={}
function S.new(api,suspended)
    suspended=suspended or setmetatable({}, {__mode="k"})
    local self={attempts=0,accepted=0,tag_confirmed=0,cancel_requests=0,fallbacks=0,serial=0}
    local function pending(phase) return phase=="AWAIT_TAG" or phase=="TAG_CONFIRMED" or phase=="CANCEL_SENT" end
    function self:stop(handoff,reason)
        if self.target and pending(self.phase) then
            if handoff==true and self.phase=="CANCEL_SENT" and api.own_tag(self.target,self.owner)==true then
                self.handoffs=(self.handoffs or 0)+1
                suspended[self.target]=self.owner
                self.last_terminal="HANDOFF_ACCEPTED_NOT_EFFECT"
            else
                -- A late tag after settings/reload is also ambiguous. Do not
                -- initiate a second companion request for the same live unit.
                suspended[self.target]=self.owner
                self.last_terminal=self.phase=="CANCEL_SENT" and "CANCEL_UNRESOLVED_MANUAL" or "TAG_UNRESOLVED_MANUAL"
                api.release(self.target,self.owner)
            end
        end
        self.target=nil;self.owner=nil;self.phase=nil;self.deadline=nil
        self.serial=self.serial+1
    end
    function self:manual(target,owner,serial)
        if self.target~=target or self.owner~=owner or self.serial~=serial
            or self.phase=="COMPLETE_OBSERVED" then return false end
        if self.target and pending(self.phase) then
            suspended[self.target]=self.owner
            api.release(self.target,self.owner)
        end
        self.phase="MANUAL"
        return true
    end
    function self:observe_completion(target,owner)
        if not target or self.target~=target or self.owner~=owner then return false end
        -- Observe actual decoder progress separately from tag acceptance.
        -- A completion ends this live handoff, but does not prove who caused it.
        local observation=api.observe and api.observe(target,owner)
        self.last_observation=observation
        if observation=="DECODER_FINISHED_OBSERVED" then
            if self.phase~="COMPLETE_OBSERVED" then
                if pending(self.phase) then api.release(target,owner) end
                self.completed_observed=(self.completed_observed or 0)+1
            end
            suspended[target]=owner
            self.phase="COMPLETE_OBSERVED";self.deadline=nil
            return true
        end
        return false
    end
    function self:step(target,owner,t,allow)
        if self.target~=target or self.owner~=owner then self:stop();self.target=target;self.owner=owner end
        if not target or not allow then return false end
        if self:observe_completion(target,owner) then return true end
        if self.phase=="COMPLETE_OBSERVED" then return true end
        if suspended[target]~=nil then
            self.phase="MANUAL"
            return true
        end
        if not self.phase then
            self.attempts=self.attempts+1
            if api.request(target,owner)==true then
                self.accepted=self.accepted+1;self.phase="AWAIT_TAG";self.deadline=t+1.5
            else self.phase="REJECTED" end
        end
        if self.phase=="AWAIT_TAG" then
            if api.own_tag(target,owner)==true then self.phase="TAG_CONFIRMED";self.tag_confirmed=self.tag_confirmed+1
            elseif t>=self.deadline then
                suspended[target]=owner
                api.release(target,owner);self.phase="MANUAL";self.fallbacks=self.fallbacks+1
            end
        end
        if self.phase=="TAG_CONFIRMED" and (not api.own_tag(target,owner) or t>=self.deadline) then
            suspended[target]=owner
            api.release(target,owner);self.phase="MANUAL";self.fallbacks=self.fallbacks+1
        end
        return self.phase=="AWAIT_TAG" or self.phase=="TAG_CONFIRMED" or self.phase=="CANCEL_SENT"
    end
    function self:cancel_ready(target,owner)
        return self.target==target and self.owner==owner and self.phase=="TAG_CONFIRMED" and api.own_tag(target,owner)==true
    end
    function self:cancel_sent(t,serial)
        if self.serial~=serial or self.phase~="TAG_CONFIRMED" then return false end
        self.phase="CANCEL_SENT";self.deadline=t+1.5;self.cancel_requests=self.cancel_requests+1
        return true
    end
    function self:check_cancel_timeout(t)
        if self.phase=="CANCEL_SENT" and t>=self.deadline then
            suspended[self.target]=self.owner
            api.release(self.target,self.owner);self.phase="MANUAL";self.fallbacks=self.fallbacks+1
        end
    end
    return self
end
return S
