-- HOTFIX83: favor the real j_head center over an inherited edge-of-head offset.
-- The native damage/TTK selector retains ownership of head/body decisions.
local M = {}
M.VERSION = 83
M.ARRIVED = 0.015
M.MAX_STEP = 0.080
M.STEP_INTERVAL = 0.08
M.MAX_ROUTE_LENGTH = 0.65
M.ALTERNATE_TTL = 0.45

local function separation(a,b)
    if not a or not b then return math.huge end
    local ok,d=pcall(Vector3.distance,a,b)
    return ok and d or math.huge
end

local function head_ray(tools,cam_pos,point,unit)
    local ok,hit,_,_,zone=pcall(tools.ray,cam_pos,point,unit)
    return ok and hit==true and zone=="head"
end

local function apply(target,point,zone_center,cam_pos,cam_fwd,tools)
    local delta=point-cam_pos
    local distance=Vector3.length(delta)
    if distance<=0.05 then return false end
    local err=tools.angle(cam_fwd,delta)
    if err>tools.limit(target) then return false end
    local offset=point-zone_center
    if Vector3.length(offset)>0.65 then return false end
    target.point_box:store(point)
    target.motion_anchor13=Vector3Box(offset)
    target.node_name="__reticle_hit"
    target.error=err
    target.distance=distance
    target.path82_controlled=true
    return true
end

function M.new()
    local state={unit=nil,weapon=nil,last_step=-100,goal=nil,goal_until=0,steps=0}
    function state:reset()
        self.unit=nil
        self.weapon=nil
        self.last_step=-100
        self.goal=nil
        self.goal_until=0
        self.steps=0
    end

    function state:guide(target,old,t,cam_pos,cam_fwd,tools)
        if not target or not target.unit or target.objective or target.smart_melee
            or target.corruptor or target.rescue_focus or target.hit_zone~="head"
            or target.point_group=="manual" or not target.point_box
            or not tools or not tools.zone_point or not tools.node_point
            or not tools.locked_point or not tools.ray or not tools.angle or not tools.limit
            or not cam_pos or not cam_fwd then
            self:reset()
            return false
        end
        -- Manual head input has priority over automatic centering.
        if old and old.unit==target.unit and old.point_group=="manual" then
            self:reset()
            return false
        end
        -- A former torso or a different enemy is not a verified head incumbent.
        if old and (old.unit~=target.unit or old.hit_zone~="head"
            or old.objective or old.smart_melee or old.point_group=="manual"
            or old.template_name~=target.template_name) then
            old=nil
        end
        if self.unit~=target.unit or self.weapon~=target.template_name then
            self:reset()
            self.unit=target.unit
            self.weapon=target.template_name
        end
        t=tonumber(t) or 0
        local zone_center=tools.zone_point(target.unit,"head")
        if not zone_center then return false end
        local incumbent=old and tools.locked_point(old) or nil
        local current=incumbent or target.point_box:unbox()
        if not current then return false end

        -- Preserve a recently confirmed head point between corrections without
        -- reselecting bones or running a per-frame raycast scan.
        if incumbent and t-self.last_step<M.STEP_INTERVAL then
            return apply(target,incumbent,zone_center,cam_pos,cam_fwd,tools)
        end

        self.last_step=t
        local head=tools.node_point(target.unit,"j_head")
        local preferred=nil
        if head and separation(head,zone_center)<=M.MAX_ROUTE_LENGTH
            and head_ray(tools,cam_pos,head,target.unit) then
            preferred=head
        elseif (not head or separation(head,zone_center)>0.01)
            and head_ray(tools,cam_pos,zone_center,target.unit) then
            preferred=zone_center
        else
            -- An occluded center must never replace the currently valid ray.
            self.goal=nil
            return false
        end

        -- A native economic choice may move the point toward j_neck, but only
        -- for a meaningful same-zone score gain; no blind bone cycling.
        local original=target.point_box:unbox()
        local old_score=old and tonumber(old.score) or nil
        local new_score=tonumber(target.score)
        local better=old and target.node_name=="j_neck"
            and old.node_name~=target.node_name
            and old_score and new_score and old_score-new_score>
                math.max(0.10,math.abs(old_score)*0.06)
        if better and separation(original,preferred)<=M.MAX_ROUTE_LENGTH
            and head_ray(tools,cam_pos,original,target.unit) then
            local diff=original-zone_center
            self.goal={x=diff.x,y=diff.y,z=diff.z}
            self.goal_until=t+M.ALTERNATE_TTL
        end
        if target.node_name=="j_head" then self.goal=nil end
        if self.goal and t<=self.goal_until then
            local alt=zone_center+Vector3(self.goal.x,self.goal.y,self.goal.z)
            if head_ray(tools,cam_pos,alt,target.unit) then
                preferred=alt
            else
                self.goal=nil
            end
        else
            self.goal=nil
        end

        local travel=separation(current,preferred)
        if travel<=M.ARRIVED then
            -- The chosen native candidate can change every frame. Retain the
            -- centered incumbent even when the reticle already hits the head.
            return apply(target,current,zone_center,cam_pos,cam_fwd,tools)
        end
        if travel>M.MAX_ROUTE_LENGTH then return false end
        local step=math.min(M.MAX_STEP,travel)
        local next_point=current+(preferred-current)*(step/travel)
        if not head_ray(tools,cam_pos,next_point,target.unit) then
            self.goal=nil
            return false
        end
        if not apply(target,next_point,zone_center,cam_pos,cam_fwd,tools) then
            return false
        end
        self.last_step=t
        self.steps=self.steps+1
        return true
    end
    return state
end
return M
