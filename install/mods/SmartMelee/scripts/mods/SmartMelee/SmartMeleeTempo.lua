-- v4.5.49: trade idle guarding for verified attack windows, never assume stagger.
local M={}
local function finite(v)
    return type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
-- One policy implementation. Scalar entry avoids constructing a transient
-- table on the existing defense hot path; retain the table contract for callers.
function M.finish_window_values(enabled,manual_block,melee,exact,soft,geometry,hard,other_threat,blockable,finish,wait,lead,tti)
    if not enabled then return false,"disabled_setting" end
    if manual_block then return false,"manual_block" end
    if not melee then return false,"no_melee" end
    if not exact then return false,"timing_unknown" end
    if not soft then return false,"not_soft" end
    if not geometry then return false,"geometry" end
    if hard then return false,"hard_threat" end
    if other_threat then return false,"other_threat" end
    if not blockable then return false,"blockability" end
    if not finite(finish) or finish<0 then return false,"damage_window_unknown" end
    if not finite(wait) or wait<0 then return false,"chain_wait_unknown" end
    if not finite(lead) or lead<0 or not finite(tti) or tti<=0 then return false,"timing_unknown" end
    -- Both intervals are measured from the current native observation. The
    -- block transition must be legal; do not treat a future guess as admission.
    if math.max(finish,wait)+lead+0.05<tti then return true,"accepted" end
    return false,"timing_budget"
end
-- Leave an ongoing windup/sweep in control until the next reachable guard
-- transition plus the measured reaction window would consume the budget.
function M.guard_due(rec,kind,plan,tti,window)
    if kind~="windup" and kind~="sweep" then return true end
    if not rec or rec.family~="melee" or rec.is_horde~=true or rec.hard_disabler
        or rec.timing_confidence~="exact" or rec.target_me~=true or rec.intersects~=true
        or rec.committed~=true or not plan or plan.too_late then return true end
    local tags=rec.tags or {}
    if tags.elite or tags.special or tags.monster or tags.witch or tags.captain or tags.cultist_captain then return true end
    if not finite(tti) or not finite(window) or window<=0 or not finite(plan.wait)
        or plan.wait<0 or not finite(plan.lead) or plan.lead<0 then return true end
    return tti<=plan.wait+math.max(window,plan.lead)
end
function M.finish_window(a)
    return M.finish_window_values(a.enabled,a.manual_block,a.melee,a.exact,a.soft,a.geometry,a.hard,a.other_threat,
        a.blockable,a.finish,a.chain_wait,a.lead,a.tti)
end
function M.hold(base,native,tti,enabled,exact,soft,multi)
    if not enabled or not exact or not soft or multi or type(tti)~="number" then return base end
    return math.max(native or 0,0.16,tti+0.075)
end
function M.release_floor(enabled,native)
    return math.max(native or 0,enabled and 0.08 or 0.22)
end
return M
