-- Native camera-recoil feedback for the EXISTING bounded tracking controller.
-- No recoil component writes, synthetic mouse input or independent camera control.
local M={}
local function finite(n)
    return type(n)=='number' and n==n and n>-math.huge and n<math.huge
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
-- SmartRecoil owns visual recoil dynamically. Do not mutate persisted DMF values.
function M.smartrecoil_active(unit,weapon)
    if type(get_mod) ~= 'function' then return false end
    local ok, owner = pcall(get_mod, 'SmartRecoil')
    if not ok or not owner or type(owner.is_rcs_owner_active) ~= 'function' then
        return false
    end
    local worked, active = pcall(owner.is_rcs_owner_active, owner, unit, weapon)
    return worked and active == true
end
function M.new(reader)
    local api={state=nil,stats={samples=0,boosted=0,missing=0,resets=0}}
    function api:reset()
        if self.state then
            self.state=nil
            self.stats.resets=self.stats.resets+1
        end
    end
    function api:adjust(unit,weapon,now,dt,mode)
        if M.smartrecoil_active(unit,weapon) then
            if self.state ~= nil then self:reset() end
            return 1, 'smartrecoil-owns-recoil'
        end
        if not unit or not finite(now) or not finite(dt) or dt<=0 or dt>0.08 then
            self:reset();return 1,'invalid-frame'
        end
        local previous = self.state
        local same = previous and previous.unit == unit and previous.weapon == weapon and previous.mode == mode
        local ok,pitch,yaw,shots,shooting,fixed_t,component=pcall(reader,unit,same and previous or nil)
        if not ok or not finite(pitch) or not finite(yaw)
            or not finite(shots) or shooting~=true or shots<2 then
            self.stats.missing=self.stats.missing+1
            self:reset()
            return 1,'no-native-recoil-series'
        end
        same = same and previous.component == component
        if same and fixed_t~=nil and fixed_t==previous.fixed_t and shots==previous.shots then
            return 1,'same-native-observation'
        end
        local old_t,old_fixed,old_shots,old_p,old_y
        if same then
            old_t,old_fixed,old_shots,old_p,old_y=previous.t,previous.fixed_t,previous.shots,previous.p,previous.y
        end
        local sample=previous or {}
        sample.unit,sample.weapon,sample.mode=unit,weapon,mode
        sample.p,sample.y,sample.t,sample.fixed_t,sample.shots=pitch,yaw,now,fixed_t,shots
        sample.component=component
        self.state=sample
        self.stats.samples=self.stats.samples+1
        if not old_t or now<=old_t or now-old_t>0.12 or shots<old_shots
            or (fixed_t and old_fixed and fixed_t<old_fixed) then
            return 1,'first-sample'
        end
        local dp=pitch-old_p
        local dy=yaw-old_y
        local change_squared = dp*dp + dy*dy
        if not finite(change_squared) or change_squared > 0.12*0.12 then return 1,'outlier' end
        local magnitude_squared = pitch*pitch + yaw*yaw
        local previous_squared = old_p*old_p + old_y*old_y
        if magnitude_squared <= previous_squared then return 1,'no-recoil-growth' end
        local growth = math.sqrt(magnitude_squared) - math.sqrt(previous_squared)
        if not finite(growth) then return 1,'outlier' end
        local multiplier=clamp(1+growth/0.050,1,1.16)
        if multiplier>1.008 then self.stats.boosted=self.stats.boosted+1 end
        return multiplier,'measured-camera-recoil'
    end
    return api
end
function M.native_reader(unit, previous)
    local ok, pitch, yaw, shots, shooting, fixed, component = pcall(function()
        local data = ScriptUnit.has_extension(unit, 'unit_data_system')
        if not data then return end
        local control = data:read_component('recoil_control')
        if not control or control.recoiling ~= true or control.shooting ~= true
            or not finite(control.num_shots) or control.num_shots < 2 then return end
        local time = require('scripts/utilities/fixed_frame').get_latest_fixed_time()
        if not finite(time) then return end
        local recoil = data:read_component('recoil')
        if not recoil then return end
        if previous and previous.component == recoil and previous.fixed_t == time
            and previous.shots == control.num_shots then
            return previous.p, previous.y, control.num_shots, true, time, recoil
        end
        local weapon = ScriptUnit.has_extension(unit, 'weapon_system')
        local template = weapon and weapon:recoil_template()
        if not template then return end
        local native = require('scripts/utilities/recoil')
        local p, y = native.first_person_offset(template, recoil, data:read_component('movement_state'),
            data:read_component('locomotion'), data:read_component('inair_state'))
        return p, y, control.num_shots, true, time, recoil
    end)
    if ok then return pitch, yaw, shots, shooting, fixed, component end
end
return M
