-- Native directional nearest-target rule, not an assignment to _selected_index.
return function(A,settings)
    local atan2=math.atan2 or math.atan
    local function nearest(targets,p,selected,a)
        a=atan2(math.sin(a),math.cos(a))
        local best,index=math.huge,nil
        for i=1,#targets do
            local q=targets[i]
            if i~=selected and A.xy(q) then
                local dx,dy=q.x-p.x,q.y-p.y
                local angle=math.abs(atan2(dy,dx)-a)
                if angle>math.pi then angle=2*math.pi-angle end
                local score=math.sqrt(dx*dx+dy*dy)+angle*settings.drill_move_distance_power
                if angle<math.pi/3 and score<best then best,index=score,i end
            end
        end
        return index
    end
    local function observe_move(s,m,t)
        if not s.move_pending then return end
        local all,correct=m:targets(),m:correct_targets()
        local targets=all and all[s.stage]
        local goal=correct and correct[s.stage]
        local p,selected=m:cursor_position(),m:selected_index()
        local changed=s.move_identity_invalid or s.stage~=s.move_stage or m._start_seed~=s.move_seed
            or type(targets)~="table" or #targets~=settings.drill_stage_targets or goal~=s.move_goal
        if not changed then
            for i=1,#targets do
                local q=targets[i]
                if not A.xy(q) or q.x~=s.move_layout[2*i-1] or q.y~=s.move_layout[2*i] then changed=true;break end
            end
        end
        if changed or not A.xy(p) or (selected~=nil and (not A.finite(selected) or selected~=math.floor(selected) or not targets[selected])) then
            s.move_identity_invalid=true;s.manual=true;s.recovery="MOVE_CONTEXT_CHANGED_REENTER"
            return s.recovery
        end
        if selected~=s.move_selected and selected~=nil then
            if selected~=s.move_expected_index then
                s.manual=true;s.move_failed=true;s.recovery="MOVE_REPLY_UNCORRELATED"
                -- A server-side, observed execution of this exact native axis
                -- call is terminal even if the result differs from our route.
                -- Never treat it as arrival at the intended target.
                if s.native_move_terminal51 then
                    s.move_pending=nil;s.native_move_terminal51=nil
                    s.recovery="MOVE_NATIVE_DIVERGED_MANUAL"
                end
                return s.recovery
            end
            -- Cursor and search time arrive in separate native RPCs. Never
            -- confirm a newly selected target using the previous search clock.
            local search=m._search_time
            if not A.finite(search) or (A.finite(s.move_search_before) and search<=s.move_search_before) then
                if t>=s.move_deadline then
                    s.move_failed=true;s.manual=true;s.recovery="MOVE_SEARCH_ACK_TIMEOUT";return s.recovery
                end
                return "WAIT_NATIVE_SEARCH_ACK"
            end
            s.move_pending=nil;s.move_failed=nil;s.native_move_terminal51=nil;s.move_search_before=nil
            s.next_move=t+settings.drill_move_delay
            return "MOVE_ACK"
        end
        if s.native_move_terminal51 then
            s.native_move_terminal51=nil;s.move_pending=nil;s.move_failed=true;s.manual=true
            s.recovery="MOVE_NATIVE_NO_ARRIVAL_MANUAL";return s.recovery
        end
        if t>=s.move_deadline then s.move_failed=true;s.manual=true;s.recovery="MOVE_ACK_TIMEOUT";return s.recovery end
        return "WAIT_CURSOR_ACK"
    end
    local function observe_axis(s,m,x,y)
        local all,correct=m:targets(),m:correct_targets()
        local targets=all and all[s.move_stage]
        local p=m:cursor_position()
        if m:current_stage()~=s.move_stage or m._start_seed~=s.move_seed
            or not correct or correct[s.move_stage]~=s.move_goal
            or m:selected_index()~=s.move_selected or not A.xy(p)
            or p.x~=s.move_origin_x52 or p.y~=s.move_origin_y52
            or type(targets)~="table" or #targets~=settings.drill_stage_targets then return false end
        for i=1,#targets do
            local q=targets[i]
            if not A.xy(q) or q.x~=s.move_layout[2*i-1] or q.y~=s.move_layout[2*i] then return false end
        end
        s.move_axis_x51,s.move_axis_y51=x,y
        s.move_expected_index=nearest(targets,p,s.move_selected,atan2(-y,x))
        return true
    end
    return {observe_move=observe_move,observe_axis=observe_axis,plan=function(s,m,t)
        local p=m:cursor_position()
        local all=m:targets()
        local correct=m:correct_targets()
        local targets=all and all[s.stage]
        local goal=correct and correct[s.stage]
        local selected=m:selected_index()
        if not A.xy(p) or type(targets)~="table" or #targets~=settings.drill_stage_targets or not goal or not A.xy(targets[goal]) then return 0,0,false,"WAIT_NATIVE_TARGET" end
        if s.move_pending then return 0,0,false,observe_move(s,m,t) end
        if selected==goal then
            if m:is_searching() and m:search_percentage(t)>=1 then return 0,0,true,"SEARCH_CONFIRMED" end
            return 0,0,false,"WAIT_NATIVE_SEARCH"
        end
        if t<(s.next_move or 0) then return 0,0,false,"WAIT_MOVE_DELAY" end
        -- _last_move is authoritative only on the server. Equality is rejected
        -- by native on_axis_set; do not issue an input that cannot be accepted.
        if m._is_server==true then
            if not A.finite(m._last_move) then return 0,0,false,"WAIT_NATIVE_MOVE_CLOCK" end
            if t<=m._last_move+settings.drill_move_delay then return 0,0,false,"WAIT_NATIVE_MOVE_DELAY" end
        end
        for i=1,#targets do if not A.xy(targets[i]) then return 0,0,false,"WAIT_NATIVE_TARGET" end end
        local q=targets[goal]
        local angle=atan2(q.y-p.y,q.x-p.x)
        local chosen=nil
        for k=0,24 do
            local a=angle+((k%2==0 and 1 or -1)*math.ceil(k/2))*math.pi/36
            if nearest(targets,p,selected,a)==goal then chosen=a;break end
        end
        if not chosen then
            -- Edges follow the native direction/selection rule. Explore each
            -- board vertex once, retaining the first move of the shortest route.
            local queue,seen={{position=p,index=selected}},{}
            if selected then seen[selected]=true end
            local head=1
            while head<=#queue and not chosen do
                local current=queue[head];head=head+1
                for i=1,#targets do
                    local dest=targets[i]
                    if i~=current.index then
                        local a0=atan2(dest.y-current.position.y,dest.x-current.position.x)
                        for k=0,24 do
                            local a=a0+((k%2==0 and 1 or -1)*math.ceil(k/2))*math.pi/36
                            local n=nearest(targets,current.position,current.index,a)
                            if n and not seen[n] then
                                seen[n]=true
                                local first=current.first or a
                                if n==goal then chosen=first;break end
                                queue[#queue+1]={position=targets[n],index=n,first=first}
                            end
                        end
                        if chosen then break end
                    end
                end
            end
            if not chosen then return 0,0,false,"NO_DIRECTIONAL_ROUTE" end
        end
        s.move_layout=s.move_layout or {}
        for i=1,#targets do
            if not A.xy(targets[i]) then return 0,0,false,"WAIT_NATIVE_TARGET" end
            s.move_layout[2*i-1],s.move_layout[2*i]=targets[i].x,targets[i].y
        end
        s.move_search_before=m._search_time
        s.move_origin_x52,s.move_origin_y52=p.x,p.y
        s.move_pending,s.move_selected,s.move_deadline=true,selected,t+1.5
        s.move_expected_index=nearest(targets,p,selected,chosen)
        s.move_stage,s.move_seed,s.move_goal=s.stage,m._start_seed,goal;s.move_identity_invalid=nil
        s.move_axis_x51,s.move_axis_y51=math.cos(chosen),-math.sin(chosen);s.native_move_terminal51=nil;s.move_issue_t51=t
        return math.cos(chosen),-math.sin(chosen),false,"MOVE_REQUEST"
    end}
end
