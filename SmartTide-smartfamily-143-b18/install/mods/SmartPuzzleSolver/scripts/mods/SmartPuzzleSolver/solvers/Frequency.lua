return function(A,settings)
    return {plan=function(s,m,t)
        if m._is_server then return 0,0,false,"NATIVE_HOST_FREQUENCY_MANUAL" end
        local p,q=m:frequency(),m:target_frequency()
        if not A.xy(p) or not A.xy(q) or q.x<settings.frequency_width_min_scale or q.x>settings.frequency_width_max_scale or q.y<settings.frequency_height_min_scale or q.y>settings.frequency_height_max_scale then return 0,0,false,"WAIT_NATIVE_FREQUENCY" end
        local dx,dy=q.x-p.x,q.y-p.y
        local margin=settings.frequency_success_margin
        if math.abs(dx)<margin*.55 and math.abs(dy)<margin*.55 then return 0,0,true,"TARGET_ALIGNED" end
        return A.clamp(dx*2,-1,1),A.clamp(dy*2,-1,1),false,"ALIGN_FREQUENCY"
    end}
end
