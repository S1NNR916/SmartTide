local M={}
function M.new(sample,log)
    local last,next_sample,next_log,paused,below=nil,0,0,false,nil
    return function(now)
        if type(now)~='number' or now~=now then return false end
        if last and now<last then next_sample,next_log,below=0,0,nil end
        last=now
        if now<next_sample then return not paused end
        next_sample=now+1
        local ok,kb=pcall(sample)
        if not ok or type(kb)~='number' or kb~=kb or kb<0 or kb==math.huge then return not paused end
        local mb=kb/1024
        local previous=paused
        if mb>=704 then paused=true;below=nil
        elseif paused and mb<=640 then
            below=below or now
            if now-below>=30 then paused=false;below=nil end
        elseif paused then below=nil end
        if previous~=paused or now>=next_log then
            next_log=now+60
            pcall(log,string.format('MEMORY57 lua_mib=%.1f admission=%s soft_limit_mib=704 resume_mib=640 sample=GC_COUNT',mb,paused and 'PAUSED' or 'OPEN'))
        end
        return not paused
    end
end
function M.progress(result)
    local r=type(result)=='table' and result or {}
    return r.reason=='SELL' or r.reason=='MASTERY' or r.reason=='REPLACED_KEEP_NEEDED' or r.reason=='OWNED57_CATALOG_BATCH_PENDING' or (tonumber(r.marks_changed56) or 0)>0
end
function M.retry_delay(progress,failures)
    if progress then return 5,0 end
    failures=math.min((tonumber(failures) or 0)+1,4)
    return math.min(120*2^(failures-1),600),failures
end
return M
