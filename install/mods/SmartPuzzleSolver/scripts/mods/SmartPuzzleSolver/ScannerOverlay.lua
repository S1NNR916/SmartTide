-- NEXT43: target lifetime and rendered token are distinct. Registry absence
-- is not a scan receipt. Never retain a visible token on unknown visibility.
local S={}
function S.new(api)
    local self={owned={},targets={},dirty=true,next_t=0,scans=0,changes=0,visibility_reads=0,ensure_calls=0,states={},reasons={}}
    local function note(u,reason)
        self.reasons[reason]=(self.reasons[reason] or 0)+1
        if api.transition then api.transition(u,reason) end
    end
    local function state(u,reason)
        if self.states[u]~=reason then self.states[u]=reason;note(u,reason) end
    end
    local function hide(u,reason)
        state(u,reason)
        local e=self.owned[u]
        if not e then return end
        if api.alive(u) then api.clear(u,e) elseif api.forget then api.forget(u,e) end
        self.owned[u]=nil;self.changes=self.changes+1
    end
    local function forget(u,reason)
        if self.targets[u] or self.owned[u] or self.states[u] then hide(u,reason) end
        self.targets[u]=nil;self.states[u]=nil
    end
    function self:stop()
        for u in pairs(self.targets) do hide(u,"CONTEXT_END") end
        for u in pairs(self.owned) do hide(u,"CONTEXT_END") end
        if self.epoch and api.end_context then api.end_context(self) end
        self.targets={};self.states={};self.epoch=nil;self.dirty=true;self.next_t=0
    end
    function self:suspend(reason)
        for u in pairs(self.targets) do hide(u,reason or "CONTEXT_UNKNOWN") end
        for u in pairs(self.owned) do hide(u,reason or "CONTEXT_UNKNOWN") end
        self.dirty=true
    end
    function self:invalidate() self.dirty=true end
    function self:on_inactive(u)
        forget(u,"NATIVE_INACTIVE");self.dirty=true
    end
    function self:update(t,epoch,enabled)
        if not enabled then self:stop();return end
        if not epoch then self:suspend();return end
        if self.epoch~=epoch then self:stop();self.epoch=epoch end
        if not self.dirty and t<self.next_t and t>=self.next_t-.25 then return end
        self.next_t=t+.25;self.dirty=false;self.scans=self.scans+1
        local units=api.collect(epoch)
        if type(units)~="table" then self:suspend("REGISTRY_UNKNOWN");self.dirty=false;return end
        local zone_active=api.zone_active and api.zone_active(epoch)
        if zone_active==false then
            for u in pairs(self.targets) do forget(u,"NO_ACTIVE_SCAN_ZONE") end
            return
        elseif zone_active~=true then
            self:suspend("ZONE_ACTIVE_UNKNOWN");self.dirty=false;return
        end
        local from,world
        if api.prepare then from,world=api.prepare() end
        -- The registry and active extension are observed once per target in
        -- this synchronous poll; absent members are revalidated separately.
        local function visit(u,r,e,known,membership)
            if known==false then forget(u,"NATIVE_INACTIVE");return end
            if not e then if r then hide(u,"EXTENSION_UNKNOWN") end;return end
            if r and r.extension~=e then forget(u,"EXTENSION_REPLACED");r=nil end
            if not r then
                if membership~=true then return end
                r={extension=e,last_seen=t};self.targets[u]=r;note(u,"NATIVE_TARGET_ADDED")
            else r.last_seen=t end
            if api.zone_identity and membership==true then
                local identity=api.zone_identity(epoch,u)
                if identity then r.zone=identity end
            end
            local zone_status=r.zone and api.zone_still_active and api.zone_still_active(epoch,r.zone)
            if membership==false or (not membership and zone_status==false) then forget(u,"ZONE_REPLACED")
            elseif membership~=true then hide(u,"REGISTRY_TEMPORARY_MISSING")
            else
                self.visibility_reads=self.visibility_reads+1
                local visible=api.visible(u,e,from,world)
                if visible==true then
                    local new=self.owned[u]~=e
                    self.ensure_calls=self.ensure_calls+1
                    local ok,observed,event=api.ensure(u,e,new)
                    observed=observed or (ok==true and "TOKEN_OWNED" or "TOKEN_PENDING")
                    if event then note(u,event) end
                    if ok==true then
                        state(u,observed)
                        if new then self.owned[u]=e;self.changes=self.changes+1 end
                    else hide(u,observed) end
                else hide(u,visible==false and "LOS_BLOCKED" or "VISIBILITY_UNKNOWN") end
            end
        end
        for u in pairs(units) do
            if not api.alive(u) then forget(u,"DESPAWN")
            else
                local e,known=api.active(u)
                visit(u,self.targets[u],e,known,true)
            end
        end
        for u,r in pairs(self.targets) do
            if not units[u] then
                if not api.alive(u) then forget(u,"DESPAWN")
                else
                    local e,known=api.active(u)
                    local membership=api.belongs and api.belongs(epoch,u)
                    visit(u,r,e,known,membership)
                end
            end
        end
    end
    function self:summary_r8()
        local targets,owned,visible,priority,eligible=0,0,0,0,0
        for _ in pairs(self.targets) do targets=targets+1 end
        for u in pairs(self.owned) do
            owned=owned+1
            if self.states[u]=="TOKEN_LAYER_VISIBLE" then visible=visible+1 end
            if self.states[u]=="TOKEN_NATIVE_PRIORITY" then priority=priority+1 end
        end
        for _,v in pairs(self.states) do
            if v=="TOKEN_LAYER_VISIBLE" or v=="TOKEN_LAYER_HIDDEN" or v=="TOKEN_NATIVE_PRIORITY"
                or v=="TOKEN_PENDING" or v=="TOKEN_OWNED" or v=="FOREIGN_TOKEN" then eligible=eligible+1 end
        end
        return targets,owned,visible,priority,eligible
    end
    return self
end
return S
