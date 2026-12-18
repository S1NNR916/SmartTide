-- HOTFIX24. Cached native sweep envelope AND swept-volume contact prediction.
-- No +2m sensor shell, lunge prediction, weapon mutation or synthetic input.
-- This is an upper bound of exported geometry, NOT proof of a live physics hit.
local M = {}
local function finite(x)
    return type(x)=='number' and x==x and x>-math.huge and x<math.huge
end
local function positive(x) return finite(x) and x>0 end
local function frame_at(t,times)
    local prev=0
    for i,v in ipairs(times) do
        if t<v then
            return math.abs(v-t)<math.abs(t-prev) and i or math.max(1,i-1)
        end
        prev=v
    end
    return #times
end
local function length(x,y,z) return math.sqrt(x*x+y*y+z*z) end
-- Segment against a box in one native frame's orientation. The game casts the
-- box along the translation using BOTH endpoint rotations (ActionSweep).
local function swept_box(f,g,b,x,y,z,hx,hy,hz)
    local lo,hi=0,1
    for k=1,9,4 do
        local h=k==1 and hx or (k==5 and hy or hz)
        local q=(x-f.x)*b[k]+(y-f.y)*b[k+1]+(z-f.z)*b[k+2]
        local d=(g.x-f.x)*b[k]+(g.y-f.y)*b[k+1]+(g.z-f.z)*b[k+2]
        if math.abs(d)<1e-9 then
            if math.abs(q)>h+1e-6 then return false end
        else
            local u,v=(q-h)/d,(q+h)/d
            if u>v then u,v=v,u end
            lo=math.max(lo,u);hi=math.min(hi,v)
            if lo>hi+1e-9 then return false end
        end
    end
    return true
end
local function swept_sphere(f,g,x,y,z,r)
    local dx,dy,dz=g.x-f.x,g.y-f.y,g.z-f.z
    local den=dx*dx+dy*dy+dz*dz
    local t=den>1e-12 and math.max(0,math.min(1,((x-f.x)*dx+(y-f.y)*dy+(z-f.z)*dz)/den)) or 0
    return length(x-f.x-t*dx,y-f.y-t*dy,z-f.z-t*dz)<=r+1e-6
end
function M.new(load_data, sweep_settings, clock)
    local s={cache=setmetatable({}, {__mode='k'}), owners=setmetatable({}, {__mode='k'}),loads=0}
    local scale=sweep_settings or {}
    clock=clock or os.clock
    function s:register(template)
        if type(template)~='table' then return end
        for _,action in pairs(template.actions or {}) do
            if type(action)=='table' then self.owners[action]=template end
        end
    end
    function s:action(action,template)
        if type(action)~='table' then return nil,'not-melee-sweep' end
        template=template or self.owners[action] or {}
        local gauntlet=template.name=='ogryn_gauntlet_p1_m1' and template.actions
            and template.actions.action_execute_special==action and action.kind=='melee_explosive'
        if action.kind~='sweep' and not gauntlet then return nil,'not-melee-sweep' end
        local box=action.weapon_box or template.weapon_box
        local radius=action.use_sphere_sweep==true and tonumber(action.sphere_radius) or nil
        local width=(tonumber(action.width_mod) or 1)*(tonumber(scale.sweep_width_mod) or 1)
        local height=(tonumber(action.height_mod) or 1)*(tonumber(scale.sweep_height_mod) or 1)
        local range=(tonumber(action.range_mod) or 1)*(tonumber(scale.sweep_range_mod) or 1)
        local paths={}
        for _,v in ipairs(action.sweeps or {}) do
            local a=v.anchor_point_offset or {}
            paths[#paths+1]=tostring(v.matrices_data_location)..':'..tostring(a[1])..':'..tostring(a[2])..':'..tostring(a[3])
        end
        local key=table.concat({table.concat(paths,';'),tostring(box),tostring(box and box[1]),tostring(box and box[2]),tostring(box and box[3]),tostring(action.use_sphere_sweep),tostring(radius),width,height,range,
            tostring(action.damage_window_start),tostring(action.damage_window_end)},'|')
        local old=self.cache[action]
        local now=clock()
        if old and old.key==key and (old.reach or (now>=old.checked_at and now<old.retry_at)) then return old.reach,old.reason end
        local geometry={}
        local acquisition=0
        local function done(reach,reason)
            self.cache[action]={key=key,reach=reach,reason=reason,geometry=geometry,acquisition=acquisition,checked_at=now,retry_at=now+3};return reach,reason
        end
        if action.use_sphere_sweep==true and not positive(radius) then
            return done(nil,'missing-native-sphere-radius')
        end
        if not positive(radius) and (type(box)~='table' or not positive(box[1])
            or not positive(box[2]) or not positive(box[3])) then
            return done(nil,'missing-native-geometry')
        end
        local start,finish=action.damage_window_start,action.damage_window_end
        if not finite(start) or not finite(finish) or finish<start then
            return done(nil,'missing-damage-window')
        end
        if type(action.sweeps)~='table' or #action.sweeps==0 then
            return done(nil,'missing-native-sweeps')
        end
        local maximum=0
        local function extent(x,y,z)
            local r=length(x,y,z)
            maximum=math.max(maximum,r)
            if r>1e-6 then acquisition=math.max(acquisition,math.acos(math.max(-1,math.min(1,y/r)))*180/math.pi) end
        end
        for _,sweep in ipairs(action.sweeps) do
            local path=sweep.matrices_data_location
            if type(path)~='string' or path:sub(1,8)~='content/' then
                return done(nil,'unsupported-sweep-format')
            end
            self.loads=self.loads+1
            local ok,matrices=pcall(load_data,path)
            if not ok or type(matrices)~='table' then return done(nil,'native-data-unavailable') end
            local times={}
            for t in pairs(matrices) do if finite(t) then times[#times+1]=t end end
            table.sort(times)
            if #times==0 then return done(nil,'empty-native-data') end
            local track={frames={},radius=radius,
                hx=box and box[1]*width,hy=box and box[2]*height,hz=box and box[3]*range}
            geometry[#geometry+1]=track
            local offset=sweep.anchor_point_offset or {0,0,0}
            local ax,ay,az=tonumber(offset[1]) or 0,tonumber(offset[2]) or 0,tonumber(offset[3]) or 0
            for i=frame_at(start,times),frame_at(finish,times) do
                local a=matrices[times[i]]
                if type(a)~='table' then return done(nil,'bad-matrix') end
                for _,k in ipairs({1,2,3,5,6,7,9,10,11,13,14,15}) do
                    if not finite(a[k]) then return done(nil,'bad-matrix') end
                end
                local x,y,z=a[13]+ax,a[14]+ay,a[15]+az
                if positive(radius) then
                    maximum=math.max(maximum,length(x,y,z)+radius)
                    if length(x,y,z)>1e-6 then
                        acquisition=math.max(acquisition,(math.acos(math.max(-1,math.min(1,y/length(x,y,z))))+
                            math.asin(math.min(1,radius/length(x,y,z))))*180/math.pi)
                    end
                    track.frames[#track.frames+1]={x=x,y=y,z=z,b=a,t=times[i]}
                else
                    local hx,hy,hz=box[1]*width,box[2]*height,box[3]*range
                    track.frames[#track.frames+1]={x=x+a[9]*hz,y=y+a[10]*hz,z=z+a[11]*hz,b=a,t=times[i]}
                    -- Exported matrices use their third axis for weapon length.
                    -- _modify_sweep_position adds one half length, then OBB extends +/- it.
                    for _,sx in ipairs({-1,1}) do for _,sy in ipairs({-1,1}) do for _,sz in ipairs({0,2}) do
                        extent(x+a[1]*hx*sx+a[5]*hy*sy+a[9]*hz*sz,
                            y+a[2]*hx*sx+a[6]*hy*sy+a[10]*hz*sz,
                            z+a[3]*hx*sx+a[7]*hy*sy+a[11]*hz*sz)
                    end end end
                end
            end
        end
        -- Native box sweeps translate with BOTH endpoint orientations, so a
        -- rotated endpoint box at the opposite center also belongs to the bound.
        for _,track in ipairs(geometry) do
            if not positive(track.radius) then
                for i=1,#track.frames-1 do
                    local f,g=track.frames[i],track.frames[i+1]
                    for n=1,2 do
                        local p=n==1 and f or g
                        local a=n==1 and g.b or f.b
                        for sx=-1,1,2 do for sy=-1,1,2 do for sz=-1,1,2 do
                            extent(p.x+a[1]*track.hx*sx+a[5]*track.hy*sy+a[9]*track.hz*sz,
                                p.y+a[2]*track.hx*sx+a[6]*track.hy*sy+a[10]*track.hz*sz,
                                p.z+a[3]*track.hx*sx+a[7]*track.hy*sy+a[11]*track.hz*sz)
                        end end end
                    end
                end
            end
        end
        if not positive(maximum) or maximum>20 then return done(nil,'invalid-native-envelope') end
        return done(maximum,'native-sweep-envelope')
    end
    -- Coordinates are relative to the native first-person position/rotation.
    -- A positive result is a geometric prediction, not a server hit acknowledgement.
    function s:contains24(action,template,x,y,z,elapsed)
        if not finite(x) or not finite(y) or not finite(z) then return false,'invalid-point' end
        local reach,reason=self:action(action,template)
        if not reach then return false,reason end
        local data=self.cache[action]
        if elapsed~=nil and (not finite(elapsed) or elapsed>action.damage_window_end) then
            return false,'outside-contact-time'
        end
        for _,track in ipairs(data.geometry or {}) do
            for i,f in ipairs(track.frames) do
                local g=track.frames[i+1] or f
                -- Camera evaluation during a sweep cannot recover a missed
                -- segment. Planning still uses the entire exported path.
                if elapsed and elapsed>f.t and elapsed<g.t then
                    local a=(elapsed-f.t)/(g.t-f.t)
                    f={x=f.x+a*(g.x-f.x),y=f.y+a*(g.y-f.y),z=f.z+a*(g.z-f.z),b=f.b}
                end
                if elapsed and elapsed>g.t then
                    -- Past both endpoints.
                elseif positive(track.radius) then
                    if swept_sphere(f,g,x,y,z,track.radius) then return true,'native-sphere-volume' end
                elseif swept_box(f,g,f.b,x,y,z,track.hx,track.hy,track.hz)
                    or swept_box(f,g,g.b,x,y,z,track.hx,track.hy,track.hz) then
                    return true,'native-box-volume'
                end
            end
        end
        return false,'outside-native-sweep'
    end
    -- R11 7: earliest exported sweep frame time whose swept volume contains
    -- the point (same native tracks and tests as contains24). Native
    -- ActionSweep hits victims in this order; nil when outside or unknown.
    function s:contact_t_r11(action,template,x,y,z)
        if not finite(x) or not finite(y) or not finite(z) then return nil end
        if not self:action(action,template) then return nil end
        local data=self.cache[action]
        local best
        for _,track in ipairs(data.geometry or {}) do
            for i,f in ipairs(track.frames) do
                if best and f.t>=best then break end
                local g=track.frames[i+1] or f
                local inside
                if positive(track.radius) then inside=swept_sphere(f,g,x,y,z,track.radius)
                else inside=swept_box(f,g,f.b,x,y,z,track.hx,track.hy,track.hz)
                    or swept_box(f,g,g.b,x,y,z,track.hx,track.hy,track.hz) end
                if inside then best=f.t;break end
            end
        end
        return best
    end
    function s:acquisition_angle24(action,template)
        if not self:action(action,template) then return 18 end
        return math.max(18,math.min(80,(self.cache[action].acquisition or 18)+2))
    end
    function s:moveset(template,entries,selected)
        self:register(template)
        local maximum,selected_range=0,self:action(selected,template)
        for _,entry in ipairs(entries or {}) do
            if entry.kind=='light' or entry.kind=='heavy' then
                local a=template.actions and template.actions[entry.action_name]
                local r=self:action(a,template)
                if r then maximum=math.max(maximum,r) end
            end
        end
        if selected_range then maximum=math.max(maximum,selected_range) end
        return maximum>0 and maximum or nil,selected_range
    end
    return s
end
return M
