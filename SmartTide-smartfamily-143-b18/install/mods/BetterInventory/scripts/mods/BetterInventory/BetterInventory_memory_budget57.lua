local M={}
function M.new(sample,log)
    local last,next_sample,next_log,paused,below=nil,0,0,false,nil
    return function(now)
        if type(now)~='number' or now~=now or now<0 or now==math.huge then return false end
        if last and now<last then next_sample,next_log,below=0,0,nil end
        last=now
        if now<next_sample then return not paused end
        next_sample=now+.25
        local ok,kb=pcall(sample)
        local mb=ok and type(kb)=='number' and kb==kb and kb>=0 and kb<math.huge and kb/1024 or nil
        local previous=paused
        if not mb or mb>=704 then paused=true;below=nil
        elseif paused and mb<=640 then
            below=below or now
            if now-below>=30 then paused=false;below=nil end
        elseif paused then below=nil end
        if previous~=paused or now>=next_log then
            next_log=now+60
            local estimate=mb and string.format('%.1f',mb) or 'UNAVAILABLE'
            pcall(log,string.format('MEMORY57 lua_mib=%s admission=%s soft_limit_mib=704 resume_mib=640 sample=GC_COUNT',estimate,paused and 'PAUSED' or 'OPEN'))
        end
        return not paused
    end
end

local function now()
    if not Application or type(Application.time_since_launch)~='function' then return nil end
    local ok,t=pcall(Application.time_since_launch)
    if ok and type(t)=='number' and t==t and t>=0 and t<math.huge then return t end
end

local function shared(mod)
    local state=mod._bi_memory57
    if not state then
        state={admit=M.new(function() return collectgarbage('count') end,function(message)
            mod:info('[Automatic Curio Buyer] %s',message)
        end)}
        mod._bi_memory57=state
    end
    return state
end

function M.admit(mod)
    return shared(mod).admit(now())
end

function M.begin_catalog(mod)
    local state=shared(mod)
    local t=now()
    if state.catalog or not state.admit(t) then return nil end
    local last=state.catalog_settled
    if last and t>=last and t-last<1 then return nil end
    local owner={}
    state.catalog=owner
    return function()
        if state.catalog~=owner then return end
        state.catalog=nil
        state.catalog_settled=now()
    end
end

function M.progress(result)
    local r=type(result)=='table' and result or {}
    return r.progress==true or r.reason=='SELL' or r.reason=='MASTERY' or r.reason=='REPLACED_KEEP_NEEDED' or r.reason=='OWNED57_CATALOG_BATCH_PENDING' or (tonumber(r.marks_changed56) or 0)>0
end
function M.retry_delay(progress,failures)
    if progress then return 5,0 end
    failures=math.min((tonumber(failures) or 0)+1,4)
    return math.min(120*2^(failures-1),600),failures
end
return M
