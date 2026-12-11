-- Native minigame_decode_symbols.lua:is_on_target/_calculate_cursor_time.
return function(A,settings)
    return {plan=function(s,m,t)
        local target=m:current_decode_target()
        local start=m:start_time()
        local sweep=m:sweep_duration()
        local items=m._decode_symbols_items_per_stage
        if not A.finite(target) or not A.finite(start) or not A.finite(sweep) or sweep<=0 or not A.finite(items) or items<2 or target<1 or target>items or target%1~=0 or t<start then return 0,0,false,"WAIT_NATIVE_WINDOW" end
        local width=sweep/(items-1)
        local phase=(t-start)%(2*sweep)
        if phase>sweep then phase=2*sweep-phase end
        local center=(target-1)*width
        -- Inner window, including endpoint symbols. Avoid guessing network latency.
        return 0,0,math.abs(phase-center)<=width*0.30,"WAIT_NATIVE_WINDOW"
    end}
end
