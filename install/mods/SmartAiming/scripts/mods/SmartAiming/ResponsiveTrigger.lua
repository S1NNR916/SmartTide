-- v4.5.49. Input-only controller; no weapon-state, cadence or damage changes.
-- Aim steering and the trigger have independent lifetimes. A fresh centre ray is
-- authoritative, not the render-frame aim candidate or its preferred skeleton node.
local M={}
-- Native blackboard proxies throw on unknown fields; inspect their declared
-- schema before optional observation. No guessed defaults authorize an attack.
local function field_index146(component,key) return component[key] end
local function native_field146(component,key)
    if type(component)~='table' then return nil end
    local config=rawget(component,'__config')
    if config and (type(config)~='table' or not config[key]) then return nil end
    -- A declared field can still belong to an invalidated native component.
    -- Keep the guarded read below for both schema-backed and plain proxies.
    local mt=getmetatable(component)
    if not mt or (type(mt)=='table' and not mt.__index) then return rawget(component,key) end
    local ok,value=pcall(field_index146,component,key)
    if ok then return value end
    return nil
end

function M.supports(profile)
    local mode=profile and profile.mode
    return mode and not mode.charged
        and (mode.cadence=="auto" or mode.cadence=="single"
            or (mode.cadence=="burst" and mode.native_lifecycle==true))
        and (mode.family=="hitscan" or mode.family=="chain"
            or mode.family=="pellets" or mode.family=="single-shell"
            or mode.family=="projectile" or mode.family=="stream") or false
end
local function native_clock(t)
    return type(t)=='number' and t==t and t>=0 and t<math.huge
end
-- An idle ActionHandler has the native unset start_t sentinel (-inf).
-- That is not an unknown active action. Accept this root boundary only with
-- the same weapon-action component, a new native context and exact raw input.
-- The regular finite previous-start rule remains for pre-existing actions.
function M.requested_start143(p,c)
    if not p or c.action_name~=p.action_name or not native_clock(c.action_start_t)
        or not native_clock(p.request_native_t146) or not native_clock(c.native_now)
        or c.action_start_t<p.request_native_t146-0.00001 or c.action_start_t>c.native_now then return false end
    if p.ads_root143==true then
        return native_clock(p.before_start146) and c.action_name~=p.before_action146
            and c.action_start_t>=p.before_start146
            and p.before_action_component146~=nil and c.action_component146==p.before_action_component146
            and p.before_context146~=nil and c.action_context146~=nil
            and c.action_context146~=p.before_context146
            and p.request_raw146~=nil and c.action_used_input146==p.request_raw146
    end
    if native_clock(p.before_start146) then
        if p.before_action_component146 and p.before_context146~=nil and p.request_raw146~=nil
            and (c.action_component146~=p.before_action_component146 or c.action_context146==nil
                or c.action_context146==p.before_context146 or c.action_used_input146~=p.request_raw146) then
            return false
        end
        return c.action_name~=p.before_action146 or c.action_start_t>p.before_start146
    end
    return p.before_action146=='none' and p.before_start146==-math.huge
        and p.before_action_component146~=nil and c.action_component146==p.before_action_component146
        and p.before_context146~=nil and c.action_context146~=nil and c.action_context146~=p.before_context146
        and p.request_raw146~=nil and c.action_used_input146==p.request_raw146
end
local function native_count_valid(value)
    local n=tonumber(value)
    return native_clock(n) and n or nil
end
-- An ActionShoot name is NOT an action instance. The engine may reuse the
-- same name after reload or a new ADS/action generation. Counts cannot cross
-- that boundary, and a lower counter alone never proves another shot.
local function new_native_generation(p,c,component,count)
    if not p or not p.native_seen or c.action_name~=p.action_name then return false end
    if p.native_context146~=nil and (c.action_context146~=p.native_context146
        or c.action_component146~=p.before_action_component146) then return true end
    if native_clock(p.native_start_t) and native_clock(c.action_start_t)
        and math.abs(c.action_start_t-p.native_start_t)>0.00001 then
        return true
    end
    -- On builds without a readable start_t, a changed action component plus a
    -- reset is evidence of a new generation; a new Lua wrapper alone is not.
    if (not native_clock(p.native_start_t) or not native_clock(c.action_start_t))
        and p.native_component and component and p.native_component~=component
        and count and p.native_count and count<p.native_count then
        return true
    end
    return false
end
local function advanced(a,b)
    if type(a)~='table' or type(b)~='table' then return false end
    local function inc(k) return type(a[k])=="number" and type(b[k])=="number" and a[k]>b[k] end
    return inc("fire_t") or inc("ammo_t") or (type(a.ammo)=="number" and type(b.ammo)=="number" and a.ammo<b.ammo)
end
-- Only an admitted initial or acknowledged native owner may arbitrate competing physical
-- primary edges here. This helper operates on the current fixed cache only;
-- unknown, aliased or mutated slots fail closed without a partial write.
function M.admit_continuation143(input)
    local p,h,r,i=input.pv,input.hv,input.rv,input.index
    if type(i)~='number' or type(p)~='table' or type(h)~='table' or type(r)~='table'
        or p==h or p==r or h==r or getmetatable(p) or getmetatable(h) or getmetatable(r)
        or type(p[i])~='boolean' or type(h[i])~='boolean' or type(r[i])~='boolean'
        or p[i]~=input.primary_press143 or h[i]~=input.primary_hold143
        or r[i]~=input.primary_release143 then return false end
    p[i],r[i]=false,false
    return true
end
function M.new(api)
    -- Production enables request provenance explicitly. Preserve the historical
    -- raw native-observation API for callers that do not attribute actions.
    local strict=api.require_request_provenance146==true
    local s={stats={},pending=nil,handler=nil}
    function s:note(k) self.stats[k]=(self.stats[k] or 0)+1 end
    function s:cancel(reason,release)
        if self.pending then self:note("cancel_"..(reason or "none")) end
        if self.handler and release then release(self.handler) end
        if self.pending and api.cancelled then api.cancelled() end
        self.pending=nil;self.handler=nil
    end
    function s:reset(release) self:cancel("reset",release);self.stats={} end
    function s:tick(input)
        local c=api.context(input)
        if not c then return false end -- not our local player / resimulation
        local p=self.pending
        local function stop(reason,leave_native_input)
            self:cancel(reason,not leave_native_input and function(handler)
                if handler==input.handler and not c.manual and not c.primary_conflict143 and c.allowed then api.release(input);self:note("release_frames") end
            end)
        end
        local native=c.shoot_component
        local native_count=p and native and native_count_valid(native_field146(native,'num_shots_fired'))
        local generation_changed=new_native_generation(p,c,native,native_count)
        local fresh_start=M.requested_start143(p,c)
        local owner_changed=p and (p.player~=c.player or self.handler~=input.handler or p.weapon~=c.weapon
            or p.native_seen and (c.action_name~=p.action_name or generation_changed)
            or not p.native_seen and not fresh_start and (c.action_name~=p.before_action146
                or p.before_action_component146 and c.action_component146~=p.before_action_component146
                or p.before_context146~=nil and c.action_context146~=p.before_context146))
        if not c.enabled or not M.supports(c.profile) then
            local owned=self.handler~=nil
            stop("disabled_or_legacy_mode",owner_changed)
            return owned -- one release frame, then let the old specialised path run
        end
        -- An objective transaction uses the original strict exact-unit path.
        if c.objective_owned then
            local owned=self.handler~=nil
            stop("objective",owner_changed)
            return owned -- release our stream first; objective starts on a clean frame
        end
        self:note("frames")
        -- Only this finite penance request uses the absolute native count:
        -- ActionShoot.start resets it in the exactly acknowledged context.
        if p and p.penance_rounds and p.native_seen and not owner_changed
            and p.native_component==native and native_count==p.penance_rounds
            and native_field146(native,'fire_state')=='shot' and api.burst_observed then
            api.burst_observed(p,native_count)
            stop('burst_complete');return true
        end
        if p and api.alive and not api.alive(p.target)
            and not (p.mode=='auto' and p.native_seen) then
            stop('target_dead',owner_changed);return true -- one clean edge before next live target
        end
        -- Ammo-gated special activation can change the configuration before
        -- the next tick. Native idle retains the preceding action's start
        -- time after its first cycle. Observe a new exact native context
        -- before the existing mode-change stop revokes this receipt.
        local exact_start=p and not p.native_seen and fresh_start and p.mode=='single'
            and p.before_action_component146~=nil and c.action_component146==p.before_action_component146
            and p.before_context146~=nil and c.action_context146~=nil
            and c.action_context146~=p.before_context146
            and p.request_raw146~=nil and c.action_used_input146==p.request_raw146
        local later_start=exact_start and native_clock(p.before_start146)
            and c.action_start_t>p.before_start146
        local exact_idle_start=exact_start and p.before_action146=='none'
            and (p.before_start146==-math.huge or later_start)
        local exact_chain_start=later_start and p.before_action146==p.action_name
            and native_field146(c.action_component146,'transition_type')=='chain'
            and native_field146(c.action_component146,'previous_action_name')==p.before_action146
        if exact_start and (exact_idle_start or p.ads_root143==true or exact_chain_start)
            and self.handler==input.handler and p.player==c.player and p.weapon==c.weapon
            and p.mode_key~=c.profile.mode_key and c.profile.mode.cadence=='single'
            and c.profile.damage_action_name==p.action_name and c.profile.special_active==true
            and c.profile.damage_action and c.profile.damage_action.activate_special_on_required_ammo==true
            and native_field146(c.action_component146,'special_active_at_start')==true then
            p.native_seen=true;p.native_start_t=c.action_start_t;p.native_component=c.shoot_component
            p.native_context146=c.action_context146
            local count=c.shoot_component and native_count_valid(native_field146(c.shoot_component,'num_shots_fired'))
            p.native_count=count;p.native_first_count=count
            self:note('single_start_special_boundary143')
        end
        local resources=c.profile.resources
        local empty=(resources and not resources.no_ammo_cost
            and resources.magazine~=nil and resources.magazine<=0) or c.reason=='no_ammo'
        local observe_empty=empty and p and (fresh_start or p.native_seen
            and c.action_name==p.action_name and native_clock(p.native_start_t)
            and c.action_start_t==p.native_start_t)
        if not c.allowed or c.manual or not c.active or (not c.ready and not observe_empty) or c.busy then
            stop(not c.allowed and 'input_cache_or_service' or c.manual and 'manual'
                or not c.active and 'activation' or not c.ready and (c.reason or 'not_ready')
                or c.busy and 'defense_or_companion' or 'safety',owner_changed);return true
        end
        if p and (p.weapon~=c.weapon or p.mode~=c.profile.mode.cadence or p.mode_key~=c.profile.mode_key
            or p.player~=c.player or self.handler~=input.handler) then
            -- A consumed special shell may change profile identity while the
            -- same acknowledged single-shot native action is still terminal.
            -- Observe this boundary, but never transfer the old admission.
            local native=c.shoot_component
            local count=native and native_count_valid(native_field146(native,'num_shots_fired'))
            if p.mode=='single' and p.native_seen and not owner_changed
                and p.action_name==c.action_name and native_clock(p.native_start_t)
                and c.action_start_t==p.native_start_t and native_clock(c.native_now)
                and not generation_changed
                and c.native_now>=p.native_start_t and native==p.native_component
                and native_field146(native,'fire_state')=='shot' and count and p.native_count
                and count>p.native_count then
                local delta=count-p.native_count
                self.stats.native_counter_delta146=(self.stats.native_counter_delta146 or 0)+delta
                self:note('native_shots_observed146')
                self:note('single_terminal_mode_boundary143')
                -- Diagnostic only: a mode boundary is not a target-specific
                -- shot/learning certificate. Leave the normal stop in force.
            end
            stop("weapon_or_mode_changed",owner_changed);return true
        end
        -- An accepted burst belongs to one action instance. A reused native
        -- shoot component after reload/special is not a continuation ticket.
        if p and p.mode=='burst' and p.native_seen and c.action_name~=p.action_name then
            stop('burst_interrupted',true);return true
        end
        if p and p.native_seen and c.action_name~=p.action_name then
            -- HIP/ADS/reload is a native action boundary, not a transferable
            -- shot counter. The next action must earn a fresh legal admission.
            stop('native_action_changed146',true);return true
        end
        if generation_changed then
            if not strict and p.awaiting_start146 then
                -- A newly requested same-name semi/burst action is expected to
                -- advance its generation. Accept that boundary ONCE, then keep
                -- the normal stale-generation revocation for established holds.
                p.awaiting_start146=false
                p.native_start_t=c.action_start_t;p.native_component=native
                -- The native shoot counter may be reused across actions. A
                -- fresh generation is not guaranteed to start at zero. If we
                -- subtract from zero, an already-positive count can terminate
                -- a burst before its first real new shot. Anchor both counter
                -- baselines to the first value observed IN THIS generation.
                p.native_count=native_count;p.native_first_count=native_count
            else
                stop('native_generation_changed146',true);return true
            end
        end
        if p and c.action_name==p.action_name and (p.native_seen or fresh_start or not strict) then
            if not p.native_seen then
                p.native_count=native_count
                p.native_first_count=native_count
                p.native_start_t=native_clock(c.action_start_t) and c.action_start_t or nil
                p.native_component=native
                p.native_context146=c.action_context146
            end
            p.native_seen=true
        end
        if p and p.penance_auto and p.native_seen and (not native_count or native_count>0) then
            -- The admitted native stop route reads the next false HOLD.
            -- Require room to relinquish before the next native due time.
            local due=native_field146(native,'fire_at_time')
            local step=c.native_fixed_step
            local state=native_field146(native,'fire_state')
            if native_count==1 and p.native_component==native and native_clock(due)
                and native_clock(c.native_now) and native_clock(step) and step>0
                and (state=='shot' or state=='waiting_to_shoot' and due>=c.native_now+2*step)
                and api.shot_observed then
                self:note('shot_observed')
                api.shot_observed(p,native_count)
            end
            stop('penance_auto_release')
            return true
        end
        if p and p.native_seen and native_count and p.native_count
            and native_count<p.native_count then
            -- Counter reset/wrap: baseline a new observation window, never
            -- add the old value and never claim a new shot on the reset frame.
            self:note('native_counter_reset146')
            p.native_first_count=native_count
            p.native_count=native_count
        end
        local burst_shots=p and p.native_seen and native_count
            and p.native_first_count and math.max(0,native_count-p.native_first_count) or 0
        local burst_max=p and p.mode=='burst' and tonumber(c.profile.mode.max_shots)
        -- Source: ActionShoot._next_fire_state / _set_fire_state (1.13.4).
        -- The value 'shot' is a NATIVE TERMINAL STATE, not an individual
        -- projectile notification. An unexpected short burst ends at the
        -- engine boundary instead of pinning synthetic input indefinitely.
        local burst_terminal=native and native_field146(native,'fire_state')=='shot'
        local burst_done=p and p.mode=='burst' and p.native_seen
            and ((burst_max and burst_max>0 and burst_shots>=burst_max) or burst_terminal)
        local auto_done=p and p.mode=='auto' and p.native_seen and burst_terminal
        local snapshot=api.snapshot(c.player)
        local snapshot_shot=p and (p.native_seen or not strict) and advanced(snapshot,p.before)
        local native_delta=p and p.native_seen and native_count~=nil
            and type(p.native_count)=='number' and math.max(0,native_count-p.native_count) or 0
        local native_shot=p and native_delta>0
        if native_shot then
            p.native_shots_in_generation=(p.native_shots_in_generation or 0)+native_delta
            self.stats.native_counter_delta146=(self.stats.native_counter_delta146 or 0)+native_delta
            self:note('native_shots_observed146') -- number of observation frames
        end
        if p and p.native_seen and native_count~=nil then p.native_count=native_count end
        if p and (snapshot_shot or native_shot) then
            p.awaiting_start146=false
            self:note('shot_observed')
            if api.shot_observed then api.shot_observed(p) end
            p.before=snapshot;p.deadline=c.now+math.max(.65,(c.profile.mode.shot_interval or 0)+.35)
            if p.mode=="single" then stop("single_complete");return true end
        end
        if empty then stop('no_ammo');return true end
        if burst_done then stop('burst_complete');return true end
        if auto_done then stop('native_auto_terminal');return true end
        local target,reason,zone,distance,armor=api.target(c)
        if not target then self:note(reason or "no_valid_ray");stop(reason or "ray_lost");return true end
        if p and c.now>=p.deadline then stop("unconfirmed");self:note("unconfirmed");return true end
        -- A fixed-step single-shot cannot be committed until the native action
        -- graph accepts shoot_pressed. Do not start a 650ms hold on cooldown;
        -- retry a fresh live ray on the next fixed frame instead.
        if not p and (((strict or c.profile.mode.native_lifecycle==true)
                and c.native_start_ready~=true)
            or (c.profile.mode.cadence=='single' and c.native_single_ready~=true)) then
            self:note('native_single_cooldown')
            return true
        end
        -- Reject a nontransferable target before changing any physical channel.
        if p and p.target~=target and (p.mode~='auto' or not p.native_seen) then
            stop('target_changed_before_continuation');return true
        end
        if c.primary_conflict143 then
            local continuation=p and p.native_seen and p.mode==c.profile.mode.cadence
                and (p.mode=='auto' or p.mode=='single' or p.mode=='burst')
            local initial=not p and c.primary_initial143==true and c.native_start_ready==true
            if not (continuation or initial) or not api.admit_continuation143
                or api.admit_continuation143(input)~=true then
                stop('primary_continuation_not_admitted143');return true
            end
            self:note(initial and 'primary_initial_admitted143' or 'primary_continuation_admitted143')
            if continuation then input.primary_admitted143=true end
        end
        if not p then
            local initial_count=c.action_name==c.profile.damage_action_name and native
                and native_count_valid(native_field146(native,'num_shots_fired')) or nil
            p={player=c.player,weapon=c.weapon,mode=c.profile.mode.cadence,mode_key=c.profile.mode_key,target=target,
                zone=zone,distance=distance,armor=armor,family=c.profile.mode.family,center_ray_valid=true,
                before=snapshot,deadline=c.now+math.max(.65,
                    (c.profile.mode.first_shot_delay or 0)+.35,(c.profile.mode.shot_interval or 0)+.35),
                action_name=c.profile.damage_action_name,native_seen=not strict and c.action_name==c.profile.damage_action_name or false,
                before_action146=c.action_name,before_start146=c.action_start_t,ads_root143=c.ads_root143==true,
                request_native_t146=c.native_now,request_main_t26=c.now,
                before_action_component146=c.action_component146,before_context146=c.action_context146,
                request_raw146=c.native_start_raw,
                native_count=initial_count,native_first_count=initial_count,
                native_start_t=c.action_name==c.profile.damage_action_name
                    and native_clock(c.action_start_t) and c.action_start_t or nil,
                native_component=c.action_name==c.profile.damage_action_name and native or nil,
                native_shots_in_generation=0,awaiting_start146=true}
            if api.admit_request and api.admit_request(p,c)~=true then return true end
            self.pending=p;self.handler=input.handler
            -- Press edges are emitted once. Holds continue below; the engine
            -- alone schedules the burst/automatic shots.
            if c.native_start_raw~='action_one_hold' then api.press(input) end
            self:note("starts")
            if api.request_sent then api.request_sent() end
        elseif p.target~=target then
            p.target=target;self:note("continuous_target_switch")
        end
        if p then p.zone=zone;p.distance=distance;p.armor=armor end
        -- No speculative lethal-HP wait and no preferred-zone alignment wait.
        -- Only a fresh, live hostile first hit is allowed to maintain this hold.
        api.hold(input);self:note("hold_frames")
        return true
    end
    return s
end
return M
