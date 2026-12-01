-- Smart Family 4.7.10.47 - order-preserving physical split.
-- The private shared environment replaces old one-chunk lexical upvalues.
local mod = get_mod("SmartAiming")
-- User-authorized one-time migration from 135/136 default OFF.
-- A subsequent explicit OFF survives reload/restart.
if mod:get("ranged_special_default_on137")~=true then
    mod:set("auto_ranged_special135",true)
    mod:set("ranged_special_default_on137",true)
end
mod:info("SMARTFAMILY_NEXT67.2 candidate; conservative outcome attribution and forecast guards")
local shared = setmetatable({mod=mod}, {__index=_G})
mod._native_range136=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartNativeRange')
assert(type(mod._native_range136)=='table' and type(mod._native_range136.plan)=='function',
    'HOTFIX136 native weapon range policy missing')
mod._aim_priority102=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimPriority')
mod._target_utility=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetUtility')
assert(type(mod._target_utility.choose)=='function','SmartAiming target utility missing')
assert(type(mod._aim_priority102)=='table' and type(mod._aim_priority102.adjust)=='function',
    'HOTFIX102 aim priority policy missing')
mod._boss_burster97=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingBossBurster")
assert(type(mod._boss_burster97)=="table" and type(mod._boss_burster97.boss_blocked)=="function")
mod._zone_policy19=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingZonePolicy")
mod._zones81=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimZones")
assert(type(mod._zones81)=="table","SmartAim Zones81 policy missing")
mod._path82=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimPath").new()
assert(type(mod._path82.guide)=="function","SmartAim Path82 policy missing")
-- HOTFIX85: no separate input hook. The existing SmartAiming fixed-frame owner
-- observes only the native wield edge and pauses synthetic firing until handoff.
mod._wield_guard85=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch").new()
assert(type(mod._wield_guard85.observe)=="function","SmartAim wield guard85 missing")
assert(type(mod._zone_policy19)=="table","SmartAiming zone policy missing")
mod._smart_refactor_v47 = {owner="SmartAiming", sections=8}
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext")
    assert(type(install)=="function", "SmartAiming section SmartAimingConfigurationAndContext missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility")
    assert(type(install)=="function", "SmartAiming section SmartAimingWeaponAndVisibility missing")
    install(shared)
end
do
    local Prophet87=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingProphet")
    assert(type(Prophet87)=="table" and type(Prophet87.install)=="function", "HOTFIX87 orb observer missing")
    Prophet87.install(shared)
end
do
    local Destructible88=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingDestructibles')
    assert(type(Destructible88)=='table' and type(Destructible88.install)=='function',
        'HOTFIX88 destructibles observer missing')
    Destructible88.install(shared)
end
do
    local install=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingCorruptor")
    assert(type(install)=="function", "SmartAiming Corruptor adapter missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots")
    assert(type(install)=="function", "SmartAiming section SmartAimingDamageAndWeakspots missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation")
    assert(type(install)=="function", "SmartAiming section SmartAimingTargetEvaluation missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection")
    assert(type(install)=="function", "SmartAiming section SmartAimingTargetSelection missing")
    install(shared)
end
mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartProjectileIntercept").install(shared)
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire")
    assert(type(install)=="function", "SmartAiming section SmartAimingTrackingAndFire missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingSpreadAdapter")
    assert(type(install)=="function", "SmartAiming spread adapter57 missing")
    install(shared)
end
mod._aoe116=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAoEValue')
mod._nurgle2026=mod._aoe116.nurgle2026
assert(type(mod._aoe116)=='table' and type(mod._aoe116.choose)=='function', 'HOTFIX116 AoE value scorer missing')
mod._staff_policy69=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy')
mod._shotgun61=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue").new()
assert(mod._shotgun61 and type(mod._shotgun61.aim)=="function", "Smart Shotgun policy61 missing")
-- HOTFIX62: weapon/mode native range and economic pellet admission.
local native_weapon_profiles62=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles")
mod._weaponprofiles62=native_weapon_profiles62.new()
assert(type(mod._weaponprofiles62.aim)=="function", "Native weapon profiles62 missing")
-- HOTFIX63: shared native weapon economy, including head-only, retained targets
-- and both synthetic trigger paths. No mutation of game input or stored settings.
mod._weaponprofiles63=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartWeaponAdmission").new(native_weapon_profiles62)
assert(type(mod._weaponprofiles63.admit)=="function", "Weapon admission63 missing")
function shared._weapon_admission63(player,wp,target,stage)
    if not (mod._weaponprofiles63 and wp and wp.mode and target)
        or wp.attack_type=='melee' or target.objective or target.smart_melee
        or not shared._safe_setting('smart_native_weapon_profiles62',true) then
        return true,'not_applicable'
    end
    -- Lightning staff primary is a real projectile (~60 units/s), not hitscan.
    -- Automatic LMB at a distant moving target wastes shots even when a ray
    -- reaches the silhouette at the instant the trigger is pulled. Never limit
    -- physical LMB or change a projectile trajectory / headshot solution.
    local family=wp.mode.family
    local distance=tonumber(target.distance)
    if wp.template_name=='forcestaff_p2_m1' and family=='stream'
        and distance and distance>(wp.safe_max_native_range63 or 9.5) then
        return false,'staff68-inferno-native-effective-range'
    end
    if (wp.template_name=='forcestaff_p3_m1' or wp.template_name=='forcestaff_p4_m1')
        and family=='projectile' and distance and distance>24 then
        local motion=mod._tracking_runtime_services
            and mod._tracking_runtime_services.motion
            and mod._tracking_runtime_services:motion(target.unit)
        local limit=wp.template_name=='forcestaff_p4_m1' and 29 or 25
        if (type(motion)=='number' and motion>=.03 and distance>limit)
            or (motion==nil and distance>limit+6) then
            mod._staff65_primary_distance_veto=(mod._staff65_primary_distance_veto or 0)+1
            return false,'staff68-slow-projectile-moving-range'
        end
    end
    local yaw,pitch
    -- Spread sensor is only needed by precision hitscan and single shells.
    -- Pellet economics already uses the live shotshell pattern; trajectory and
    -- flame families need their own native geometry, not a made-up spread.
    local spread=mod._penance_spread
    if (family=='hitscan' or family=='chain' or family=='single-shell')
        and spread and type(spread.current_spread_axes)=='function' and player then
        -- Share one native sensor sample across root candidates within the same
        -- render frame. Never cache through a shot/ADS change beyond 15ms.
        local now=shared._now and shared._now() or 0
        local cache=mod._admission63_spread_cache
        if cache and cache.player==player and cache.mode==wp.mode_key
            and now>=cache.at and now-cache.at<=.015 then
            yaw,pitch=cache.yaw,cache.pitch
        else
            local ok,y,pt=pcall(spread.current_spread_axes,spread,player,wp)
            if ok and type(y)=='number' and type(pt)=='number' then yaw,pitch=y,pt end
            mod._admission63_spread_cache={player=player,mode=wp.mode_key,
                at=now,yaw=yaw,pitch=pitch}
        end
    end
    local forced=mod._headshots_for_weapon and mod._headshots_for_weapon(wp)==true
    local health=shared._current_health and shared._current_health(target.unit)
    local ok,allow,reason=pcall(mod._weaponprofiles63.admit,mod._weaponprofiles63,{
        weapon=wp,target=target,now=shared._now and shared._now() or 0,
        stage=stage or 'unknown',armor=target.armor_type,health=health,
        shotgun_enabled=shared._safe_setting('smart_shotgun_value61',true),
        force_head=forced,spread_yaw_rad=yaw,spread_pitch_rad=pitch})
    if ok then return allow~=false,reason end
    if not mod._weaponprofiles63_error then
        mod._weaponprofiles63_error=true
        mod:warning('SMARTWEAPON63 native sensor fallback: %s',tostring(allow))
    end
    return true,'sensor_error_fail_open'
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger")
    assert(type(install)=="function", "SmartAiming section SmartAimingTriggerAndLedger missing")
    install(shared)
end
do
    local install=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingMeleeSweep")
    assert(type(install)=="function","SmartAiming sweep planner missing");install(shared)
end
do
    local install=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingMeleeAssist")
    assert(type(install)=="function","SmartAiming melee assist missing");install(shared)
end
do
    local install = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle")
    assert(type(install)=="function", "SmartAiming section SmartAimingRuntimeAndLifecycle missing")
    install(shared)
end
-- SmartAiming identity and DMF handlers remain in the original namespace.

-- Adapter is loaded after all private helpers; native observers have one Core owner.
do
    local install=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeTelemetry")
    assert(type(install)=="function", "SmartAiming native telemetry adapter missing")
    install(shared)
end

do
    local install=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAimingMeleeTrigger")
    assert(type(install)=="function","SmartAiming melee trigger sensor missing");install(shared)
end

-- HOTFIX18: reports the active profile, never injects input or changes settings.
local rate_chat18
if type(mod.hook_safe)=="function" then
    pcall(mod.hook_safe,mod,"ConstantElementChat","_handle_input",function(chat)
        if chat and type(chat._add_message)=="function" then rate_chat18=chat end
    end)
end
mod:command("smartaim_rate_status", "Smart Aim: active correction rate limit", function()
    local r=mod._rate_status18 or {}
    local text=string.format("SmartAim18 profile=%s configured=%s deg/s effective=%s deg/s model=%s; no sample until aim is active",
        tostring(r.profile or "not-sampled"),tostring(r.configured or "-"),
        tostring(r.effective or "-"),tostring(r.model))
    mod:info("%s",text)
    if rate_chat18 then
        local ok,c=pcall(require,"scripts/foundation/managers/chat/chat_manager_constants")
        if ok and c.ChannelTag and c.ChannelTag.PRIVATE then
            pcall(rate_chat18._add_message,rate_chat18,text,"[SmartAim]",c.ChannelTag.PRIVATE)
        end
    end
end)

mod:info("SMARTFAMILY HOTFIX146 STAGE2 verification=OFFLINE partial=true complete_stage2=false; F/G transaction protocol=SMARTTX145; no live validation")
