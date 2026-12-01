-- Conservative range forecast from measured relative distance only.
-- Never extends native sweep reach or predicts a hit without live geometry.
local M={}
local function finite(x)
    return type(x)=='number' and x==x and x>-math.huge and x<math.huge
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
function M.new()
    local s={state=setmetatable({}, {__mode='k'}),stats={samples=0,retreat=0,unknown=0}}
    function s:predict(unit,distance,now,impact_delay)
        if unit==nil or not finite(distance) or not finite(now) or not finite(impact_delay)
            or distance<0 or distance>20 then
            self.stats.unknown=self.stats.unknown+1
            return distance,'unknown'
        end
        local prior=self.state[unit]
        local dt=prior and now-prior.t or nil
        if not dt or dt<0.045 or dt>0.50 then
            self.state[unit]={t=now,d=distance,v=0,n=0}
            return distance,'warming-up'
        end
        local v=(distance-prior.d)/dt
        if not finite(v) or math.abs(v)>13 then
            self.state[unit]={t=now,d=distance,v=0,n=0}
            self.stats.unknown=self.stats.unknown+1
            return distance,'teleport-or-bad-sample'
        end
        local nv=clamp(prior.v*0.55+v*0.45,-8,8)
        prior.t,prior.d,prior.v,prior.n=now,distance,nv,math.min(20,prior.n+1)
        self.stats.samples=self.stats.samples+1
        if prior.n<2 or nv<=0.30 then return distance,'no-proven-retreat' end
        local padding=clamp(nv*clamp(impact_delay,0,0.38),0,0.65)
        if padding>0 then self.stats.retreat=self.stats.retreat+1 end
        return distance+padding,'retreat-forecast'
    end
    function s:reset() self.state=setmetatable({}, {__mode='k'}) end
    return s
end
return M
