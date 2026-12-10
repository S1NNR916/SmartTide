-- SmartPetCommander owns the native request. Each puzzle handoff carries its exact serial.
local S = {}

function S.new(api, suspended)
    suspended = suspended or setmetatable({}, {__mode = "k"})
    local self = {attempts = 0, accepted = 0, tag_confirmed = 0, cancel_requests = 0, fallbacks = 0, serial = 0}

    local function pending(phase)
        return phase == "AWAIT_TAG" or phase == "TAG_CONFIRMED" or phase == "CANCEL_SENT"
    end

    local function status()
        if not self.command_serial then return "UNAVAILABLE" end
        return api.status(self.target, self.owner, self.command_serial)
    end

    local function owned_reservation()
        local observation, owned = status()
        return observation == "OWN_TAG" or observation == "EXACT_DECODER_ACTIVE" and owned == true
    end

    local function release()
        if self.command_serial then api.release(self.target, self.owner, self.command_serial) end
    end

    local function fallback()
        suspended[self.target] = self.owner
        release()
        self.last_terminal = "LOCAL_HANDOFF_TIMEOUT"
        self.phase = "MANUAL"
        self.fallbacks = self.fallbacks + 1
    end

    function self:stop(handoff)
        if self.target and pending(self.phase) then
            suspended[self.target] = self.owner
            if handoff == true and self.phase == "CANCEL_SENT" and owned_reservation() then
                self.handoffs = (self.handoffs or 0) + 1
                self.last_terminal = "LOCAL_PUZZLE_HANDOFF_OBSERVED"
            else
                self.last_terminal = "LOCAL_HANDOFF_UNRESOLVED"
                release()
            end
        end
        self.target, self.owner, self.phase, self.deadline, self.command_serial = nil, nil, nil, nil, nil
        self.serial = self.serial + 1
    end

    -- Called only after Session has admitted a distinct local native Decode
    -- generation. Never reuse an old cancel serial or release an already
    -- dispatched independently owned companion handoff.
    function self:reenter_decode8(target, owner)
        if not target or not owner then return false end
        if self.target==target then self:stop(true) end
        suspended[target]=nil
        self.last_terminal="PREVIOUS_DECODE_GENERATION_RETIRED"
        return true
    end

    function self:manual(target, owner, serial)
        if not target or self.target ~= target or self.owner ~= owner or self.serial ~= serial
            or self.phase == "COMPLETE_OBSERVED" then return false end
        if pending(self.phase) then
            suspended[target] = owner
            release()
        end
        self.phase = "MANUAL"
        return true
    end

    function self:observe_completion(target, owner)
        if not target or self.target ~= target or self.owner ~= owner then return false end
        local observation = api.observe(target, owner)
        self.last_observation = observation
        if observation ~= "DECODER_FINISHED_OBSERVED" then return false end
        if self.phase ~= "COMPLETE_OBSERVED" then
            if pending(self.phase) then release() end
            self.completed_observed = (self.completed_observed or 0) + 1
        end
        suspended[target] = owner
        self.last_terminal = "DECODER_FINISHED_CAUSE_UNKNOWN"
        self.phase, self.deadline = "COMPLETE_OBSERVED", nil
        return true
    end

    function self:step(target, owner, t, allow)
        if self.target ~= target or self.owner ~= owner then
            self:stop()
            self.target, self.owner = target, owner
        end
        if not target or not allow then return false end
        if self:observe_completion(target, owner) or self.phase == "COMPLETE_OBSERVED" then return true end
        if suspended[target] ~= nil then self.phase = "MANUAL"; return true end
        if not self.phase then
            self.attempts = self.attempts + 1
            local accepted, command_serial = api.request(target, owner)
            if accepted == true and type(command_serial) == "number" then
                self.accepted = self.accepted + 1
                self.phase, self.deadline, self.command_serial = "AWAIT_TAG", t + 1.5, command_serial
            else
                self.phase = "REJECTED"
            end
        end
        if self.phase == "AWAIT_TAG" then
            if t >= self.deadline then
                fallback()
            elseif owned_reservation() then
                self.phase = "TAG_CONFIRMED"
                self.tag_confirmed = self.tag_confirmed + 1
            end
        elseif self.phase == "TAG_CONFIRMED" and (t >= self.deadline or not owned_reservation()) then
            fallback()
        end
        return pending(self.phase)
    end

    function self:cancel_ready(target, owner, command_serial)
        return self.target == target and self.owner == owner and self.command_serial == command_serial
            and self.phase == "TAG_CONFIRMED" and owned_reservation()
    end

    function self:cancel_sent(t, serial, command_serial)
        if self.serial ~= serial or not self:cancel_ready(self.target, self.owner, command_serial) then return false end
        self.phase, self.deadline = "CANCEL_SENT", t + 1.5
        self.cancel_requests = self.cancel_requests + 1
        return true
    end

    function self:check_cancel_timeout(t)
        if self.phase == "CANCEL_SENT" and t >= self.deadline then fallback() end
    end

    return self
end

return S
