-- HOTFIX100: conservative dog/skull attribution, no double counting.
-- Direct = exact live companion attacking_unit. Profile-only = player's unit
-- carrying a companion-specific, source-verified damage profile; NOT direct proof.
local M = {}
local companion_profiles = {
    adamant_companion_pounce="dog",
    adamant_companion_initial_pounce="dog",
    adamant_companion_human_pounce="dog",
    adamant_companion_ogryn_pounce="dog",
    adamant_companion_monster_pounce="dog",
    companion_servo_skull_flamer="skull",
    default_companion_servo_skull_lasgun_killshot="skull",
    improved_companion_servo_skull_lasgun_killshot="skull",
}
local zero_damage_profiles = {adamant_companion_no_damage_pounce=true}
local function valid(n)
    return type(n)=="number" and n==n and n>=0 and n~=math.huge
end
local function fresh()
    return {dog={hits=0,damage=0,profile_hits=0,profile_damage=0},
        skull={hits=0,damage=0,profile_hits=0,profile_damage=0}}
end
function M.profile_kind(name)
    if zero_damage_profiles[name] then return nil,"native-no-damage" end
    return companion_profiles[name],companion_profiles[name] and "dedicated-profile" or "unknown"
end
function M.new()
    local self={start_t=nil,by_kind=fresh()}
    function self:reset(t)
        self.start_t=tonumber(t)
        self.by_kind=fresh()
    end
    function self:hit(kind,damage)
        local row=self.by_kind[kind]
        local amount=tonumber(damage)
        if not row or not valid(amount) or amount==0 then return false end
        row.hits=row.hits+1
        row.damage=row.damage+amount
        return true
    end
    function self:profile_hit(kind,profile,damage)
        local native_kind=M.profile_kind(profile)
        local row=self.by_kind[kind]
        local amount=tonumber(damage)
        if not row or native_kind~=kind or not valid(amount) or amount==0 then return false end
        row.profile_hits=row.profile_hits+1
        row.profile_damage=row.profile_damage+amount
        return true
    end
    function self:report(t,reason)
        local elapsed=math.max(1,(tonumber(t) or self.start_t or 0)-(self.start_t or 0))
        local dog=self.by_kind.dog
        local skull=self.by_kind.skull
        return string.format("SMARTPET_DPS100 [%s] dog_verified=%.1f dog_hits=%d dog_dps_verified=%.2f dog_profile_only=%.1f dog_profile_hits=%d skull_verified=%.1f skull_hits=%d skull_dps_verified=%.2f skull_profile_only=%.1f skull_profile_hits=%d verified_total=%.1f verified_dps=%.2f profile_only_total=%.1f elapsed=%.1f attribution=direct-companion-vs-owner-profile-separate",
            tostring(reason or 'snapshot'),dog.damage,dog.hits,dog.damage/elapsed,
            dog.profile_damage,dog.profile_hits,skull.damage,skull.hits,skull.damage/elapsed,
            skull.profile_damage,skull.profile_hits,dog.damage+skull.damage,
            (dog.damage+skull.damage)/elapsed,dog.profile_damage+skull.profile_damage,elapsed)
    end
    return self
end
return M
