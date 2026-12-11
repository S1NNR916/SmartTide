-- SmartRecoil - independent, local first-person camera stabilizer.
local mod = get_mod("SmartRecoil")
local base = "SmartRecoil/scripts/mods/SmartRecoil/"
local State = mod:io_dofile(base .. "SmartRecoilState")
local Ranged = mod:io_dofile(base .. "SmartRecoilRanged")
local Melee = mod:io_dofile(base .. "SmartRecoilMelee")
local Diagnostics = mod:io_dofile(base .. "SmartRecoilDiagnostics")
assert(type(State) == "table" and type(Ranged) == "table" and
    type(Melee) == "table" and type(Diagnostics) == "table",
    "SmartRecoil modules could not be loaded")
local state = State.new(mod)
mod._rcs_live = true
mod._rcs_ready = false

-- Contract used by SmartAimingRecoil: dynamic, no changes to saved DMF settings.
function mod:is_rcs_owner_active(unit)
    if unit == nil then return state:active() end
    return unit == state.owner.unit and state:strength("ranged") > 0 and state:category() == "ranged"
end

local function install(name, installer)
    local ok, err = pcall(installer.install, mod, state)
    if not ok then
        state.statistics.errors = state.statistics.errors + 1
        if type(mod.error) == "function" then
            mod:error("SMARTRECOIL install failed [%s]: %s", name, tostring(err))
        elseif type(mod.info) == "function" then
            mod:info("SMARTRECOIL install failed [%s]: %s", name, tostring(err))
        end
    end
    return ok
end

local ranged_installed = install("ranged", Ranged)
local melee_installed = install("melee", Melee)
install("diagnostics", Diagnostics)
mod._rcs_ready = ranged_installed and melee_installed
mod.on_enabled = function()
    mod._rcs_live = true
end
mod.on_disabled = function()
    mod._rcs_live = false
    state:reset()
end
mod.on_unload = mod.on_disabled
mod.on_game_state_changed = function(status, state_name)
    if status == "exit" and state_name == "StateGameplay" then
        state:reset()
    elseif status == "enter" and state_name == "StateLoading" then
        state:reset()
    end
end
if type(mod.info) == "function" then
    mod:info("SMARTRECOIL BUILD 4.7.29-next68.1-r4 ready=%s ranged=%s melee=%s legacy73=runtime-handoff " ..
        "native_components=unmodified spread_template=unmodified", tostring(mod._rcs_ready),
        tostring(ranged_installed), tostring(melee_installed))
end
