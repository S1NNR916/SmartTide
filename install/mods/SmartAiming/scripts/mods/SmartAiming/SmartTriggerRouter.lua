-- HOTFIX64: one player-facing Auto-trigger switch; internal controllers are
-- mutually exclusive by the current, read-only, native weapon action profile.
-- All objective transactions and held manual LMB keep their existing owners.
local M={}
function M.route(auto_fire, profile, objective, supports)
    if auto_fire~=true then return "off" end
    -- Each beam pulse belongs to a single native press. Neither legacy
    -- charge-release nor the repeat controller owns that input sequence.
    if profile and profile.mode and profile.mode.family=="beam" then return "off" end
    if objective==true then return "legacy" end
    local mode=profile and profile.mode
    -- Never route an unverified action through the generic legacy injector.
    -- No fabricated SINGLE cadence during wield, ADS or reload transitions.
    if not mode or not profile.damage_action_name or mode.family=='unknown'
        or mode.configuration_unobserved146 then return 'off' end
    if mode and mode.native_lifecycle==true and type(supports)=='function' and supports(profile)==true then
        return 'responsive'
    end
    if mode and (mode.charged==true or mode.explosive==true or mode.cadence=="burst" or mode.cadence=="charged") then
        return "legacy"
    end
    if type(supports)=="function" and supports(profile)==true then
        return "responsive"
    end
    return "legacy"
end
function M.new(supports)
    assert(type(supports)=="function", "native responsive support query missing")
    local s={stats={responsive=0,legacy=0,off=0}}
    function s:route(auto_fire, profile, objective)
        local mode=M.route(auto_fire,profile,objective,supports)
        return mode
    end
    return s
end
return M
