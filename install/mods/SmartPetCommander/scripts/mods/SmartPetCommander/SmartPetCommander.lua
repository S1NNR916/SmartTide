-- Smart Family 4.7.10.47 - order-preserving physical split.
-- The private shared environment replaces old one-chunk lexical upvalues.
local mod = get_mod("SmartPetCommander")
local shared = setmetatable({mod=mod}, {__index=_G})
-- HOTFIX102: one-shot migration for old stored OFF values. Subsequent manual OFF
-- is respected. New installations already have auto_enabled=true in the UI.
local AUTO102_MARKER = '_smartpet102_auto_enabled_migrated'
if mod:get(AUTO102_MARKER) ~= true then
    for _, key in ipairs({'auto_enabled','dog_auto_enabled','skull_auto_enabled'}) do
        if mod:get(key) ~= true then mod:set(key, true, false) end
    end
    mod:set(AUTO102_MARKER, true, false)
end
mod._smart_refactor_v47 = {owner="SmartPetCommander", sections=11}
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext")
    assert(type(install)=="function", "SmartPetCommander section SmartPetConfigAndContext missing")
    install(shared)
end
do
    local trusted = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetTrusted")
    assert(type(trusted)=="table" and type(trusted.install)=="function", "TrustedPet91 missing")
    trusted.install(mod)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetHoundSkullState")
    assert(type(install)=="function", "SmartPetCommander section SmartPetHoundSkullState missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetTargetSelection")
    assert(type(install)=="function", "SmartPetCommander section SmartPetTargetSelection missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetThreatTracking")
    assert(type(install)=="function", "SmartPetCommander section SmartPetThreatTracking missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDoctrineAndCommands")
    assert(type(install)=="function", "SmartPetCommander section SmartPetDoctrineAndCommands missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrdersAndDetonation")
    assert(type(install)=="function", "SmartPetCommander section SmartPetOrdersAndDetonation missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions")
    assert(type(install)=="function", "SmartPetCommander section SmartPetMedicaeTransactions missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPurgatorTransactions")
    assert(type(install)=="function", "SmartPetCommander section SmartPetPurgatorTransactions missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPhysicalInput")
    assert(type(install)=="function", "SmartPetCommander section SmartPetPhysicalInput missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging")
    assert(type(install)=="function", "SmartPetCommander section SmartPetViewAndTagging missing")
    install(shared)
end
do
    local install = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle")
    assert(type(install)=="function", "SmartPetCommander section SmartPetLifecycle missing")
    install(shared)
end
-- Explicit native outcome counters for mission tests; no periodic chat.
if type(mod.command)=="function" then
    mod:command("smartpet_feedback","Show verified vs unverified auto companion orders",function()
        local line=mod._pet_order_feedback_status and mod._pet_order_feedback_status()
            or "SMARTPET ORDER FEEDBACK not initialized"
        if type(mod.info)=="function" then mod:info("%s",line) end
    end)
end
-- HOTFIX97: damage report is independent from per-order acknowledgement.
mod._pet_dps97=mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDamage").new()
if type(mod.command)=="function" then
    mod:command("smartpet_dps","Show verified pet DPS plus separate owner-attributed native-profile damage",function()
        if mod._pet_dps97 then mod:info("%s",mod._pet_dps97:report(
            Managers.time and Managers.time:time("main") or 0,"manual")) end
    end)
end
-- DMF invokes this event after actual mod loading. The same binding is
-- also checked at current discharge consumers, never by a retrying require.
local previous_all_loaded39=mod.on_all_mods_loaded
mod.on_all_mods_loaded=function(...)
    if mod._v47_bind_provider39 then mod._v47_bind_provider39() end
    if previous_all_loaded39 then return previous_all_loaded39(...) end
end
local previous_unload39=mod.on_unload
mod.on_unload=function(...)
    if mod._v47_release_provider39 then mod._v47_release_provider39() end
    if previous_unload39 then return previous_unload39(...) end
end
-- SmartPetCommander identity and DMF handlers remain in the original namespace.
