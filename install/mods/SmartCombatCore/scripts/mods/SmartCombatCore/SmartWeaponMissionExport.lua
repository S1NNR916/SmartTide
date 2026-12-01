-- Bounded per-mission diagnostics, separate from production learning models.
-- No direct file I/O. Post-scene DMF queue + quiet-Hub console chunks.
local M={}
local KEY='SmartWeaponMissionReports21_v1'
local function checksum(s)
    local a,b=1,0;for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
    return string.format('%.0f',b*65536+a)
end
M.checksum=checksum
function M.new(core)
    local Codec=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatLearningExport')
    local store=core:get(KEY)
    if type(store)~='table' or store.schema~=1 or type(store.pending)~='table' then
        store={schema=1,pending={},recent={},serial=0,exported=0}
    end
    local api={store=store,job=nil,quiet=0,elapsed=0,error=nil}
    local function save()
        local ok,err=pcall(core.set,core,KEY,store,false)
        if not ok then api.error=tostring(err);core:warning('SMARTWEAPON21 queue snapshot failed: %s',api.error) end
    end
    local function make(report)
        local data=Codec.encode_payload(report);local b64=Codec.encode_base64(data)
        return {id=report.mission.id,data=b64,bytes=#data,adler=checksum(data),n=math.ceil(#b64/950),at=1,started=false}
    end
    function api:next_id()
        store.serial=(tonumber(store.serial) or 0)+1
        local utc=os and os.date and os.date('!%Y%m%d_%H%M%S') or 'unknown'
        return 'W21_'..utc..'_'..tostring(store.serial)
    end
    function api:enqueue(report)
        assert(type(report)=='table' and report.format=='SmartWeaponMission' and report.mission.id,'invalid report')
        store.pending[#store.pending+1]=report
        -- Soft bound: flush oldest at a scene boundary instead of silently dropping a run.
        while #store.pending>32 do
            core:warning('SMARTWEAPON21 backlog >32: completing oldest export at scene boundary')
            if not self:pump(100000) then break end
        end
        save()
    end
    function api:pump(budget)
        if #store.pending==0 then return true end
        if not self.job then
            local ok,j=pcall(make,store.pending[1])
            if not ok then self.error=tostring(j);return false end
            self.job=j
        end
        local j=self.job
        if not j.started then
            core:info('SMARTWEAPON|BEGIN|%s|%d|%d|%s',j.id,j.n,j.bytes,j.adler)
            j.started=true
        end
        local stop=math.min(j.n,j.at+math.max(1,budget or 8)-1)
        for i=j.at,stop do core:info('SMARTWEAPON|PART|%s|%d|%s',j.id,i,j.data:sub((i-1)*950+1,i*950)) end
        j.at=stop+1
        if j.at>j.n then
            core:info('SMARTWEAPON|END|%s|%d|%s',j.id,j.n,j.adler)
            local report=table.remove(store.pending,1)
            store.exported=(tonumber(store.exported) or 0)+1
            store.recent=store.recent or {};store.recent[#store.recent+1]=report
            while #store.recent>3 do table.remove(store.recent,1) end
            core:info('SMARTWEAPON21 EXPORTED mission=%s weapons=%d bytes=%d checksum=%s',j.id,#report.weapons,j.bytes,j.adler)
            self.job=nil;self.error=nil;save()
            return true
        end
        return false
    end
    function api:tick(dt,hub)
        if not hub then self.quiet=0;self.elapsed=0;return end
        local step=type(dt)=='number' and math.max(0,math.min(dt,.5)) or 0
        self.quiet=self.quiet+step;self.elapsed=self.elapsed+step
        if self.quiet>=4 and self.elapsed>=.20 and #store.pending>0 then
            self.elapsed=0
            local ok,err=pcall(self.pump,self,8)
            if not ok then self.error=tostring(err);self.quiet=0;core:warning('SMARTWEAPON21 export retry: %s',self.error) end
        end
    end
    function api:flush_all()
        -- Called on clean unload (never on a damage/hit update).
        local limit=64
        while #store.pending>0 and limit>0 do
            local ok,done=pcall(self.pump,self,100000)
            if not ok or not done then break end
            limit=limit-1
        end
        save()
    end
    function api:summary()
        local recent=store.recent or {}
        return {schema=1,format='SmartWeaponMissionIndex',pending=#store.pending,
            exported=tonumber(store.exported) or 0,error=self.error,last=recent[#recent],
            location='SMARTWEAPON BEGIN/PART/END in console logs; exporter collects ALL complete missions',
            persistent_key=KEY,production_learning_unchanged=false,weapon_report_schema_unchanged=true,outcome_feedback_version="22.1"}
    end
    return api
end
return M
