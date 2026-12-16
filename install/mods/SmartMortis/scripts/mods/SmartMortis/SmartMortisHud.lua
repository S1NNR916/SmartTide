-- Observe native queue and current context, never rewrite HUD fields or RPCs.
local M={}
local function matches(context,n)
    if type(context)~="table" or type(n)~="table" or n.is_choice_notification~=true
        or context.is_choice~=true or (context.is_buff_family==true)~=(n.is_buff_family==true)
        or context.wave_num~=(n.wave_num or 0) or context.state~=n.state
        or type(context.buffs)~="table" or type(n.buffs)~="table" or #context.buffs~=#n.buffs then return false end
    for i,v in ipairs(context.buffs) do if v.buff_name~=n.buffs[i] then return false end end
    return true
end
function M.new()
    local self={queue=setmetatable({},{__mode="k"}),contexts=setmetatable({},{__mode="k"}),attempted=setmetatable({},{__mode="k"})}
    function self:queued(hud,n)
        self.hud=hud
        -- Native appends the matching choice context at the end; older queued
        -- contexts with identical text retain their original generation.
        local q=hud._queue_context
        local item=type(q)=="table" and q[#q]
        if matches(item,n) and self.queue[item]==nil then self.queue[item]=n end
    end
    function self:before_update(hud)
        self.hud=hud
        if type(hud._context)=="table" and next(hud._context)==nil then
            local q=hud._queue_context
            return type(q)=="table" and self.queue[q[1]] or nil
        end
    end
    function self:after_update(hud,n)
        if matches(hud._context,n) then self.contexts[hud._context]=n end
    end
    function self:matches(hud,n)
        return hud~=nil and n~=nil and self.contexts[hud._context]==n and matches(hud._context,n)
    end
    function self:ready(n)
        local h=self.hud
        if not self:matches(h,n) or self.attempted[n] or h._context.buff_chosen
            or not h._states or h._states.view~="active" or h._states.buffs~="active"
            or h._is_visible~=true or h._using_input~=true or h._tactical_overlay_active
            or h._await_input_release or type(h._buffs_timer)~="number" or h._buffs_timer~=h._buffs_timer
            or h._buffs_timer==math.huge or h._buffs_timer<=0
            or type(h._buff_widgets)~="table" or #h._buff_widgets~=#n.buffs
            or type(h._handle_choice_resolution)~="function" then return nil end
        for _,w in ipairs(h._buff_widgets) do
            local hs=w.content and w.content.hotspot
            if not hs or hs.disabled or hs.is_pressed or hs.on_pressed or hs.on_hover_enter then return nil end
        end
        return h
    end
    function self:choose(n,index)
        local h=self:ready(n)
        if not h or type(index)~="number" or index~=math.floor(index) or not n.buffs[index] then return false end
        self.attempted[n]=true
        local ok=pcall(h._handle_choice_resolution,h,index,false)
        return ok and h._context.buff_chosen==index
    end
    function self:destroy(h) if self.hud==h then self.hud=nil end end
    return self
end
return M
