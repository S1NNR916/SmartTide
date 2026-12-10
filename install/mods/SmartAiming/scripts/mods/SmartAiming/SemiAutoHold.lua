-- HOTFIX55: optional physical-LMB semi-automatic repeat. Same existing
-- HumanInputHandler input buffer; no new native hooks, RPM, ammo or RPC changes.
-- All decisions are fail-closed and require native legal action readiness.
local M={}
local function finite(x)
    return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge
end
local function advanced(a,b)
    if type(a)~='table' or type(b)~='table' then return false end
    for _,key in ipairs({'fire_t','ammo_t'}) do
        if finite(a[key]) and finite(b[key]) and a[key]>b[key] then return true end
    end
    return finite(a.ammo) and finite(b.ammo) and a.ammo<b.ammo
end
function M.supports(profile)
    local mode=profile and profile.mode
    if type(mode)~='table' or mode.cadence~='single' or mode.charged then return false end
    local family=mode.family
    return family=='hitscan' or family=='chain' or family=='single-shell' or family=='pellets' or family=='projectile'
end
function M.new()
    local s={state=nil,stats={}}
    function s:note(reason) self.stats[reason]=(self.stats[reason] or 0)+1 end
    function s:reset() self.state=nil end
    function s:tick(c)
        if type(c)~='table' or not c.enabled or not c.allowed or not c.physical
            or not c.player or not c.weapon or not M.supports(c.profile)
            or not c.ready or c.manual_busy or c.defense_busy or not c.pressed_cache
            or type(c.index)~='number' or not finite(c.now) then
            if self.state then self:note('cancel') end
            self.state=nil
            return false
        end
        local state=self.state
        if not state or state.player~=c.player or state.weapon~=c.weapon then
            state={player=c.player,weapon=c.weapon,await=false,before=c.snapshot,started=c.now}
            self.state=state
            self:note('armed')
        end
        if advanced(c.snapshot,state.before) then
            state.await=false
            state.before=c.snapshot
            state.last_ack=c.now
            self:note('native_shots')
        end
        -- The original physical press belongs to the player and is left intact.
        if c.pressed then
            if not state.await then
                state.await=true
                state.before=c.snapshot
                state.started=c.now
            end
            return true
        end
        if state.await then
            if c.now-state.started<0.55 then return true end
            -- A request without a native shot acknowledgement never loops fast.
            state.await=false
            state.before=c.snapshot
            state.last_timeout=c.now
            self:note('native_timeout')
        end
        if state.last_timeout and c.now-state.last_timeout<0.20 then return true end
        -- After an actual native shot, introduce no additional artificial
        -- gap: the action graph below already owns the earliest next press.
        -- The timeout backoff above applies only to an UNACKNOWLEDGED request.
        -- The native action graph is the authority for when the next round
        -- can legally start (including shell-by-shell reload interrupts).
        if c.native_press_ready~=true then
            self:note('native_cooldown')
            return true
        end
        -- Admission is evaluated at the actual repeat edge, not at render time.
        -- No new press may inherit a prior lock's permission. Physical presses
        -- and the acknowledgement/cooldown path above remain untouched.
        if type(c.admit_repeat)~='function' or c.admit_repeat()~=true then
            self:note('current_contact_unverified34')
            return true
        end
        c.pressed_cache[c.index]=true
        state.await=true
        state.before=c.snapshot
        state.started=c.now
        self:note('synthetic_presses')
        return true
    end
    return s
end
return M
