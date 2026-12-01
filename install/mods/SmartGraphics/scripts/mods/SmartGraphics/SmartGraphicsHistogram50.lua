-- Same bucket midpoint and exact slow-sample semantics as NEXT49.
local M={}
function M.quantiles(bucket,bin_ms,bins,with_p999)
    if bucket.count<=0 then return nil,nil end
    local r1=math.max(1,math.floor((bucket.count-1)*.99+1))
    local r2=with_p999 and math.max(1,math.floor((bucket.count-1)*.999+1)) or nil
    local seen,p1,p2=0,nil,nil
    for i=1,bins do
        seen=seen+(bucket.bins[i] or 0)
        if not p1 and seen>=r1 then p1=(i-.5)*bin_ms end
        if r2 and not p2 and seen>=r2 then p2=(i-.5)*bin_ms end
        if p1 and (not r2 or p2) then return p1,p2 end
    end
    local slow=bucket.slow_ms
    if #slow>0 then table.sort(slow) end
    local function tail(rank)
        if #slow==0 then return bins*bin_ms end
        return slow[math.min(#slow,math.max(1,rank-seen))]
    end
    return p1 or tail(r1),r2 and (p2 or tail(r2)) or nil
end
return M
