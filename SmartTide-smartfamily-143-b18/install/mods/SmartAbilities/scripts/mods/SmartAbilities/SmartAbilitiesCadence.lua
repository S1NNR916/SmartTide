-- HOTFIX140 bounded opportunity polling, not a forced ability activation.
-- Pure policy. Does not modify resources, animation or player input.
local M = {}
function M.interval(snapshot)
    if type(snapshot) ~= 'table' then return 0.22 end
    local abilities = type(snapshot.abilities) == 'table' and snapshot.abilities or {}
    local claw = abilities.cryptic_chordclaw
    if snapshot.valid == true and snapshot.normal_state == true
        and snapshot.smart_melee_lmb == true and snapshot.ui ~= true
        and snapshot.manual ~= true and snapshot.busy ~= true
        and snapshot.defense ~= true and snapshot.reloading ~= true
        and type(claw) == 'table' and claw.ready == true
        and claw.active ~= true and tonumber(claw.charges)
        and tonumber(claw.charges) >= 4 then
        -- May observe a native idle gap sooner, but never cancel a manual LMB,
        -- bypass a busy-weapon gate or spend a charge without confirmation.
        return 0.11
    end
    return 0.22
end
return M
