-- Native axes accelerate x and -y. Native replication is position only.
-- Time-based velocity in units/sec, not frame displacement times dt.
return function(A,settings)
    local B={}
    function B.observe(s,x,y,t)
        if not A.finite(x) or not A.finite(y) or not A.finite(t) then return end
        local dt=s.pos_t and t-s.pos_t
        if dt and dt>0 and dt<=.5 then
            local vx,vy=(x-s.px)/dt,(y-s.py)/dt
            local a=1-math.exp(-dt*18)
            s.vx=(s.vx or vx)*(1-a)+vx*a
            s.vy=(s.vy or vy)*(1-a)+vy*a
        elseif not dt or dt<0 or dt>.5 then s.vx,s.vy=nil,nil end
        if not dt or dt~=0 then s.px,s.py,s.pos_t=x,y,t end
    end
    function B.plan(s,m,t)
        local p=m:position()
        if not A.xy(p) then return 0,0,false,"WAIT_NATIVE_POSITION" end
        local vx,vy
        if m._is_server and A.xy(m._speed) then
            vx,vy=m._speed.x,m._speed.y
        else
            if not s.pos_t or t-s.pos_t>.5 or t-s.pos_t<-.25 or s.vx==nil then return 0,0,false,"WAIT_POSITION_REPLICA" end
            vx,vy=s.vx,s.vy
        end
        -- Critically damped-ish PD in native acceleration units. Counter radial push.
        local x=A.clamp((-4*p.x-3.1*vx)/settings.balance_move_ratio,-1,1)
        local y=A.clamp((4*p.y+3.1*vy)/settings.balance_move_ratio,-1,1)
        return x,y,false,"BALANCE_CONTROL"
    end
    return B
end
