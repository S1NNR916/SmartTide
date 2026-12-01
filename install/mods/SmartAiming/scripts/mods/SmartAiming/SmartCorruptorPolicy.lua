-- HOTFIX15. Pure acquisition/commit policy; no engine calls or input writes.
local M = {}
local function finite(t) return type(t)=="number" and t==t and math.abs(t)<math.huge end
function M.new() return {reason="idle", commits=0, releases=0} end
function M.release(s,reason)
    if s.group~=nil then s.releases=s.releases+1 end
    s.group,s.owner,s.started,s.expires=nil,nil,nil,nil
    s.reason=reason or "released"
end
function M.commit(s,group,owner,t)
    if group==nil or owner==nil or not finite(t) then return false end
    if s.group~=group or s.owner~=owner then s.started=t;s.commits=s.commits+1 end
    s.group,s.owner,s.expires,s.reason=group,owner,t+12,"native-shot"
    return true
end
function M.active(s,t,owner)
    if s.group==nil then return false end
    if not finite(t) or owner~=s.owner or t<s.started or t>s.expires or t-s.started>120 then
        M.release(s,"expired-or-owner-changed");return false
    end
    return true
end
function M.choose(s,t,owner,enemy,other,growth,emergency)
    if emergency then M.release(s,"critical-rescue");return enemy or other end
    if M.active(s,t,owner) then
        -- A briefly emerging/occluded eye is NOT permission to aim through it,
        -- nor to let ordinary enemies steal the transaction every other frame.
        return growth and growth.growth_group==s.group and growth or nil
    end
    return enemy or other or growth
end
function M.zone_ok(name,zone)
    return name=="corruptor_pustule" and zone=="center_mass"
        or name=="corruptor_body" and zone=="head"
end
return M
