return function(A,settings)
    local function valid_cursor(p,w,h,cw,ch)
        return A.finite(w) and A.finite(h) and A.finite(cw) and A.finite(ch)
            and A.xy(p) and p.x==math.floor(p.x) and p.y==math.floor(p.y)
            and p.x>=1 and p.x<=w-cw+1 and p.y>=1 and p.y<=h-ch+1
    end
    local function same_contents(snapshot,values)
        if type(snapshot)~="table" or type(values)~="table" or #snapshot~=#values then return false end
        for i=1,#values do if snapshot[i]~=values[i] then return false end end
        return true
    end
    local function observe_move(s,m,t)
        if not s.move_pending then return end
        local p=m:cursor_position()
        if s.move_identity_invalid or s.stage~=s.move_stage or m._start_seed~=s.move_seed
            or not same_contents(s.board_snapshot,m:symbols())
            or not same_contents(s.target_snapshot,m:current_decode_target())
            or not valid_cursor(p,m._board_width,m._board_height,m._cursor_width,m._cursor_height) then
            s.move_identity_invalid=true;s.manual=true;s.recovery="MOVE_CONTEXT_CHANGED_REENTER"
            return s.recovery
        end
        if p.x~=s.move_x or p.y~=s.move_y then
            if p.x~=s.move_expected_x or p.y~=s.move_expected_y then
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
            -- Native cursor has no per-action ID. Exact adjacent readback is
            -- position-consistent, not a proof of who moved it.
            s.move_pending=nil;s.move_failed=nil
            return "MOVE_ACK"
        end
        if s.native_move_terminal51 then
            s.native_move_terminal51=nil;s.move_pending=nil;s.move_failed=true;s.manual=true
            s.recovery="MOVE_NATIVE_NO_ARRIVAL_MANUAL";return s.recovery
        end
        if t>=s.move_deadline then
            s.move_failed=true;s.manual=true;s.recovery="MOVE_ACK_TIMEOUT"
            return s.recovery
        end
        return "WAIT_CURSOR_ACK"
    end
    return {observe_move=observe_move,plan=function(s,m,t)
        local p=m:cursor_position()
        local target=m:current_decode_target()
        local symbols=m:symbols()
        local w,h,cw,ch=m._board_width,m._board_height,m._cursor_width,m._cursor_height
        if w~=settings.decode_search_board_width or h~=settings.decode_search_board_height or cw~=settings.decode_search_cursor_width or ch~=settings.decode_search_cursor_height or not valid_cursor(p,w,h,cw,ch) or type(target)~="table" or type(symbols)~="table" or #target~=cw*ch or #symbols~=w*h then return 0,0,false,"WAIT_NATIVE_BOARD" end
        if s.move_pending then return 0,0,false,observe_move(s,m,t) end
        local changed=s.board~=symbols or s.target~=target or s.stage~=s.cached_stage or not s.matches50
        if not changed then
            for i=1,#symbols do if s.board_snapshot[i]~=symbols[i] then changed=true;break end end
            if not changed then for i=1,#target do if s.target_snapshot[i]~=target[i] then changed=true;break end end end
        end
        if changed then
            s.board,s.target,s.cached_stage=symbols,target,s.stage
            s.board_snapshot=s.board_snapshot or {};s.target_snapshot=s.target_snapshot or {}
            for i=1,#symbols do s.board_snapshot[i]=symbols[i] end
            for i=1,#target do s.target_snapshot[i]=target[i] end
            s.matches50={}
            for y=1,h-ch+1 do for x=1,w-cw+1 do
                local same=true
                for dy=0,ch-1 do
                    for dx=0,cw-1 do
                        if symbols[x+dx+(y+dy-1)*w]~=target[dx+dy*cw+1] then same=false;break end
                    end
                    if not same then break end
                end
                if same then s.matches50[#s.matches50+1]={x=x,y=y} end
            end end
        end
        local best=math.huge;s.tx,s.ty=nil,nil
        for _,candidate in ipairs(s.matches50 or {}) do
            local dist=math.abs(candidate.x-p.x)+math.abs(candidate.y-p.y)
            if dist<best then best,s.tx,s.ty=dist,candidate.x,candidate.y end
        end
        if not s.tx then return 0,0,false,"WAIT_NATIVE_TARGET" end
        if p.x==s.tx and p.y==s.ty then
            if m:is_on_target()~=true then return 0,0,false,"NATIVE_TARGET_DISAGREES" end
            return 0,0,true,"TARGET_SELECTED"
        end
        local x=A.clamp(s.tx-p.x,-1,1)
        local y=x==0 and A.clamp(p.y-s.ty,-1,1) or 0
        s.move_pending,s.move_x,s.move_y,s.move_deadline=true,p.x,p.y,t+1.5
        s.move_expected_x,s.move_expected_y=p.x+x,p.y-y
        s.move_stage,s.move_seed=s.stage,m._start_seed;s.move_identity_invalid=nil
        s.move_axis_x51,s.move_axis_y51=x,y;s.native_move_terminal51=nil;s.move_issue_t51=t
        return x,y,false,"MOVE_REQUEST"
    end}
end
