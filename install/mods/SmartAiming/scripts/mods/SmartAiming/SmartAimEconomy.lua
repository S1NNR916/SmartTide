-- HOTFIX74: pre-steering native spread/economic agreement with SmartTrigger.
-- No game-state writes, camera writes or trigger input. Tests are read-only.
local M={}
function M.eligible(c)
    return type(c)=='table' and c.auto_fire==true and c.trigger==true
        and c.spread_gate==true and c.manual~=true and c.objective~=true
        and c.melee~=true and c.urgent~=true and c.player~=nil
        and c.target~=nil and c.profile~=nil and c.point~=nil
        and type(c.distance)=='number' and c.distance>0.05
end
function M.new(test)
    local self={cache=nil,stats={checks=0,veto=0,passed=0,errors=0,skipped=0,
        cached=0,last_reason='-'}}
    function self:reset()
        self.cache=nil
        self.stats={checks=0,veto=0,passed=0,errors=0,skipped=0,cached=0,last_reason='-'}
    end
    function self:allows(c)
        if not M.eligible(c) then
            self.stats.skipped=self.stats.skipped+1
            return true,'native-or-manual'
        end
        local prior=self.cache
        local pt=c.point
        local weapon=c.weapon_key or tostring(c.profile)
        local now=c.now or 0
        if prior and prior.target==c.target and prior.player==c.player
            and prior.weapon==weapon and prior.zone==c.zone
            and prior.force_head==c.force_head
            and prior.mortis_revision30==c.mortis_revision30
            and now>=prior.now and now-prior.now<0.075
            and math.abs((pt.x or 0)-prior.x)<0.12
            and math.abs((pt.y or 0)-prior.y)<0.12
            and math.abs((pt.z or 0)-prior.z)<0.12 then
            self.stats.cached=self.stats.cached+1
            return prior.allowed,prior.reason
        end
        self.stats.checks=self.stats.checks+1
        local ok,allowed,reason=pcall(test,c)
        if not ok then
            self.stats.errors=self.stats.errors+1
            self.stats.last_reason='read-only-spread-error'
            return true,'read-only-spread-error'
        end
        local permit=allowed~=false
        self.stats[permit and 'passed' or 'veto']=self.stats[permit and 'passed' or 'veto']+1
        self.stats.last_reason=tostring(reason or (permit and 'spread-allow' or 'spread-veto'))
        self.cache={target=c.target,player=c.player,weapon=weapon,zone=c.zone,
            mortis_revision30=c.mortis_revision30,
            force_head=c.force_head,now=now,x=pt.x or 0,y=pt.y or 0,z=pt.z or 0,
            allowed=permit,reason=self.stats.last_reason}
        return permit,self.stats.last_reason
    end
    return self
end
return M
