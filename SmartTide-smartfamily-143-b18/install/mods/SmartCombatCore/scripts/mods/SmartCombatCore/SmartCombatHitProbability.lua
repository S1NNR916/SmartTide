-- Evidence-gated, persistent probability calibration. A hit-only stream is
-- selection-biased: it MUST NOT increase probabilities without confirmed misses.
local M = {}
local MAX_CONTEXTS, MAX_SAMPLE, FLUSH_INTERVAL = 320, 2048, 20
local function finite(v, fallback)
    v = tonumber(v)
    return v and v == v and v ~= math.huge and v ~= -math.huge and v or fallback
end
local function clamp(v, a, b) return math.max(a, math.min(b, finite(v, a))) end
local function token(v, limit)
    return tostring(v or 'unknown'):gsub('[^%w_%.%-]+', '_'):sub(1, limit or 32)
end
local function revision()
    return token(rawget(_G, 'LOCAL_CONTENT_REVISION') or 'unknown', 24)
end
local function context(ctx)
    ctx = type(ctx) == 'table' and ctx or {}
    return table.concat({ revision(), token(ctx.feature, 24), token(ctx.weapon, 42),
        token(ctx.armor, 30), token(ctx.zone, 24), token(ctx.shape, 24),
        token(ctx.distance, 12), token(ctx.scope, 28) }, '|'):sub(1, 192)
end
local function read_db(raw)
    local db = {schema=1, serial=0, hits=0, misses=0, unknown=0, contexts={}}
    if type(raw) ~= 'table' or raw.schema ~= 1 then return db end
    db.serial=clamp(raw.serial,0,1000000000)
    db.hits=clamp(raw.hits,0,1000000000)
    db.misses=clamp(raw.misses,0,1000000000)
    db.unknown=clamp(raw.unknown,0,1000000000)
    if type(raw.contexts)=='table' then
        local n=0
        for k,v in pairs(raw.contexts) do
            if n>=MAX_CONTEXTS then break end
            if type(k)=='string' and #k<=200 and type(v)=='table' then
                db.contexts[k]={hit=clamp(v.hit,0,MAX_SAMPLE), miss=clamp(v.miss,0,MAX_SAMPLE),
                    last=clamp(v.last,0,1000000000)}
                n=n+1
            end
        end
    end
    return db
end
function M.new(core, opts)
    opts=opts or {}
    local owner = opts.owner or core
    local key = 'SmartCombatHitProbability_Evidence45'
    local raw=owner and owner.get and owner:get(key)
    local db=read_db(raw)
    local count=0
    for _ in pairs(db.contexts) do count=count+1 end
    local dirty=false
    local last_flush=-FLUSH_INTERVAL
    local function clock()
        if type(opts.now)=='function' then return finite(opts.now(),0) end
        local m=rawget(_G,'Managers')
        local time=m and m.time
        if time and type(time.time)=='function' then
            local ok,t=pcall(time.time,time,'main')
            if ok then return finite(t,0) end
        end
        return 0
    end
    local api={}
    api.context=context
    function api.observe(ctx, outcome, evidence)
        if outcome ~= true and outcome ~= false then
            db.unknown=db.unknown+1;dirty=true;return false
        end
        if evidence ~= 'native_attack_report' and evidence ~= 'local_sweep_no_contact'
            and evidence ~= 'native_projectile_miss' and evidence ~= 'local_sweep_contact' then
            db.unknown=db.unknown+1;dirty=true;return false
        end
        local k=context(ctx)
        local slot=db.contexts[k]
        if not slot then
            if count>=MAX_CONTEXTS then
                local oldest, seq
                for id,v in pairs(db.contexts) do
                    if not seq or v.last<seq then oldest,seq=id,v.last end
                end
                if oldest then db.contexts[oldest]=nil;count=count-1 end
            end
            slot={hit=0,miss=0,last=0}
            db.contexts[k]=slot;count=count+1
        end
        if slot.hit+slot.miss>=MAX_SAMPLE then
            slot.hit=math.floor(slot.hit/2);slot.miss=math.floor(slot.miss/2)
        end
        if outcome then slot.hit=slot.hit+1;db.hits=db.hits+1
        else slot.miss=slot.miss+1;db.misses=db.misses+1 end
        db.serial=db.serial+1;slot.last=db.serial;dirty=true
        return true
    end
    function api.estimate(ctx, prior)
        prior=clamp(prior,0.02,0.98)
        local slot=db.contexts[context(ctx)]
        if not slot then return prior,0,'geometric-prior' end
        local n=slot.hit+slot.miss
        -- No hit-only calibration, and no overconfident changes from few events.
        if n<12 or slot.hit<3 or slot.miss<3 then
            return prior,n,'insufficient-balanced-evidence'
        end
        local posterior=(prior*24+slot.hit)/(24+n)
        local confidence=clamp((n-9)/96,0,1)
        return clamp(prior+clamp(posterior-prior,-0.15,0.15)*confidence,0.02,0.98),n,'bounded-calibrated'
    end
    function api.flush(force)
        if not dirty then return true end
        local now=clock()
        if not force and now-last_flush<FLUSH_INTERVAL then return false end
        local ok, result=pcall(owner.set,owner,key,db,false)
        if ok and result ~= false then dirty=false;last_flush=now;return true end
        return false
    end
    function api.summary()
        return {schema=1, hits=db.hits, confirmed_misses=db.misses,
            unresolved=db.unknown, contexts=count, dirty=dirty}
    end
    function api.export_data() return db end
    return api
end
return M
