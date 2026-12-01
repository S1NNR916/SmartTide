-- Native zone identity and membership, built once per bounded scanner poll.
local M={}
function M.new()
    local self={zones=nil,active={},members={},generations=setmetatable({},{__mode='k'}),known=false,any=false}
    function self:reset()
        self.zones=nil;self.active={};self.members={}
        self.generations=setmetatable({},{__mode='k'});self.known=false;self.any=false
    end
    function self:activation(zone)
        if zone then self.generations[zone]=(self.generations[zone] or 0)+1 end
    end
    function self:refresh(zones)
        if zones~=self.zones then self.active={} end
        local map=zones and zones._unit_to_extension_map
        self.zones=zones;self.known=type(map)=='table';self.any=false
        if not self.known then
            -- Unknown private registry: neither new active identities nor a
            -- private membership projection can be produced this poll.
            self.members={}
            if zones and type(zones.scannable_units)=='function' then
            local ok,units=pcall(zones.scannable_units,zones)
            if ok and type(units)=='table' then return units end
        end
            return nil
        end
        local active,members,units_set={},{},{}
        do
            for _,z in pairs(map) do
                if z:activated() and z:is_scanning_zone() then
                    self.any=true
                    local generation=self.generations[z] or 0
                    local old=self.active[z]
                    local identity=old and old.generation==generation and old or {zone=z,generation=generation}
                    active[z]=identity
                    local units=z:scannable_units()
                    if type(units)~='table' then self.known=false
                    else
                        for _,u in ipairs(units) do
                            units_set[u]=true
                            local prior=members[u]
                            if prior==nil then members[u]=identity elseif prior~=identity then members[u]=false end
                        end
                    end
                end
            end
        end
        -- A missing private registry is an unknown observation, not a zone exit.
        -- Keep prior identities only for the same zone system; never publish
        -- stale membership or a positive visibility result while unknown.
        if self.known then self.active=active
        elseif type(map)=='table' then
            for z,identity in pairs(active) do self.active[z]=identity end
        end
        self.members=members
        if self.known then return units_set end
        -- Public native aggregate is sufficient for currently observed units,
        -- but cannot prove zone identity or long-gap retention.
        if zones and type(zones.scannable_units)=='function' then
            local ok,units=pcall(zones.scannable_units,zones)
            if ok and type(units)=='table' then return units end
        end
        return nil
    end
    function self:zone_active(zones)
        if zones==self.zones and self.known then return self.any end
    end
    function self:zone_identity(zones,u)
        if zones~=self.zones or not self.known then return nil end
        return self.members[u] or nil
    end
    function self:zone_still_active(zones,identity)
        if zones~=self.zones or not self.known then return nil end
        return identity and self.active[identity.zone]==identity or false
    end
    function self:belongs(zones,u)
        if zones~=self.zones or not self.known then return nil end
        if self.members[u] then return true end
        if not self.any then return false end
        return nil
    end
    return self
end
return M
