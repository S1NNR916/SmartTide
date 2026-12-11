-- Counterfactual ranking only. Never submits input, orders or changes rescue tiers.
local M={}
function M.compare(list,selected,better,valid,stop18)
    local prior={};local applied=false
    for _,c in ipairs(list) do
        if stop18 and stop18() then return nil end
        local v={};for k,x in pairs(c) do v[k]=x end
        v.score=c.baseline_score17 or c.score;v.original17=c
        applied=applied or math.abs(v.score-c.score)>1e-8
        prior[#prior+1]=v
    end
    if not applied then return {before=tostring(selected.unit),after=tostring(selected.unit),applied=false} end
    if stop18 and stop18() then return nil end
    table.sort(prior,better)
    local start=not stop18 and os and os.clock and os.clock();local checked=0
    for _,v in ipairs(prior) do
        if checked>=4 or (stop18 and stop18()) or (start and os.clock()-start>.002) then return nil end
        checked=checked+1
        if valid(v.original17) then
            return {before=tostring(v.unit),after=tostring(selected.unit),applied=true}
        end
    end
    return nil
end
return M
