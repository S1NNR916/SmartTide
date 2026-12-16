-- Bounded passive callback wall-clock interval measurement. No GPU/CPU attribution.
local M={}
function M.new()
    local self={}
    function self:reset()
        self.last=nil;self.count=0;self.total=0;self.worst=0;self.over100=0;self.over500=0
    end
    function self:observe(t,active)
        if active~=true or type(t)~='number' or t~=t or t<0 or t>=math.huge then
            self.last=nil;return
        end
        local previous=self.last;self.last=t
        if not previous or t<=previous then return end
        local delta=t-previous
        self.count=self.count+1;self.total=self.total+delta
        if delta>self.worst then self.worst=delta end
        if delta>.1 then self.over100=self.over100+1 end
        if delta>.5 then self.over500=self.over500+1 end
    end
    self:reset();return self
end
return M
