-- Explicit, on-demand, log-based export; no outside-game file writes and no player identifiers.
local M = {}
local alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function json_quote(s)
    return '"' .. tostring(s):gsub('\\', '\\\\'):gsub('"', '\\"')
        :gsub('\n','\\n'):gsub('\r','\\r'):gsub('\t','\\t')
        :gsub('[%z\1-\8\11\12\14-\31]', function(c) return string.format('\\u%04x', string.byte(c)) end) .. '"'
end
local function encode(v, depth)
    depth = depth or 0
    if depth > 14 then error('export nesting too deep') end
    local t = type(v)
    if t == 'nil' then return 'null' end
    if t == 'boolean' then return v and 'true' or 'false' end
    if t == 'number' then
        if v ~= v or v == math.huge or v == -math.huge then return 'null' end
        return tostring(v)
    end
    if t == 'string' then return json_quote(v) end
    if t ~= 'table' then return json_quote('[unsupported]') end
    local keys = {};local numeric=0;local highest=0
    for k in pairs(v) do
        if type(k)=='number' and k>=1 and k==math.floor(k) then numeric=numeric+1;highest=math.max(highest,k)
        elseif type(k)=='string' then keys[#keys+1]=k
        else error('unsupported JSON key') end
    end
    if numeric>0 then
        if #keys>0 or highest~=numeric then error('mixed/sparse JSON array') end
        local items={};for i=1,numeric do items[i]=encode(v[i],depth+1) end
        return '['..table.concat(items,',')..']'
    end
    table.sort(keys)
    local result = {}
    for i, k in ipairs(keys) do result[i] = json_quote(k) .. ':' .. encode(v[k], depth + 1) end
    return '{' .. table.concat(result, ',') .. '}'
end
local function base64(s)
    local out, j = {}, 1
    for i=1,#s,3 do
        local a,b,c = string.byte(s,i,i+2)
        local v = a*65536+(b or 0)*256+(c or 0)
        out[j] = alphabet:sub(math.floor(v/262144)%64+1,math.floor(v/262144)%64+1)
        out[j+1] = alphabet:sub(math.floor(v/4096)%64+1,math.floor(v/4096)%64+1)
        out[j+2] = b and alphabet:sub(math.floor(v/64)%64+1,math.floor(v/64)%64+1) or '='
        out[j+3] = c and alphabet:sub(v%64+1,v%64+1) or '='
        j = j+4
    end
    return table.concat(out)
end
local serial=0
function M.prepare(mod,learning,mode,origin)
    if not learning or type(learning.export_data)~="function" then return nil,"learning unavailable" end
    local ok,payload=pcall(learning.export_data)
    if not ok or type(payload)~="table" then return nil,"learning export_data failed: "..tostring(payload) end
    if mode ~= "full" then
        payload.models = learning.summary()
        local service=mod and mod._smart_effectiveness
        if service then
            payload.effectiveness={schema=1,probability=service.probability.summary(),
                telemetry=service.telemetry.summary(),
                math_version=service.effectiveness.VERSION,
                shot_calibration=service.shots and service.shots.summary() or nil}
        end
        payload.mode = "summary"
    else
        payload.mode = "full"
    end
    payload.modpack="4.7.10.63"
    if mod and mod._melee_trigger23 then
        local ok23,report23=pcall(mod._melee_trigger23.summary,mod._melee_trigger23)
        payload.melee_trigger23=ok23 and report23 or {available=false,error=tostring(report23)}
    end
    if mod and mod._smart_outcomes22 then
        local valid22,report22=pcall(mod._smart_outcomes22.export,mod._smart_outcomes22)
        payload.outcome_learning22=valid22 and report22 or {available=false,error=tostring(report22)}
    end
    payload.report_schema17=1
    payload.models_summary=type(learning.summary)=="function" and learning.summary() or {available=false}
    local impact=learning.impact or (mod and mod._smart_learning_impact)
    payload.learning_impact=impact and impact.export() or {available=false,reason="impact service unavailable"}
    local service=mod and mod._smart_effectiveness
    if service then
        payload.effectiveness_summary={probability=service.probability and service.probability.summary(),
            telemetry=service.telemetry and service.telemetry.summary(),
            shot_calibration=service.shots and service.shots.summary(),
            prediction_quality=service.shots and service.shots.quality17 and service.shots.quality17()}
    end
    local graphics=type(get_mod)=="function" and get_mod("SmartGraphics")
    if graphics and type(graphics.smart_graphics_report17)=="function" then
        local valid,r=pcall(graphics.smart_graphics_report17)
        payload.smartgraphics=valid and r or {available=false,error=tostring(r)}
    end
    local pet=type(get_mod)=="function" and get_mod("SmartPetCommander")
    if pet then
        payload.pet_native_evidence17={orders=pet._pet_feedback_counters or {},
            skills_last_scene=pet._skill_last_mission17 or {},
            skill_learning_influence={available=false,reason="native skill counters are not evidence of a learned skill selector"}}
    end
    payload.interpretation17={counters_since="HOTFIX17 (no invented historical backfill)",
        changed="difference from a read-only baseline on the same candidates, not causal outcome improvement",
        prediction="TTK and FPS deltas are labelled predicted or observed; unknown outcomes are not failures",
        durability="DMF remains live storage; graphics write/close and checksum readback are not fsync guarantees"}
    local success,json=pcall(encode,payload)
    if not success then return nil,"serialization failed: "..tostring(json) end
    local encoded=base64(json)
    local size=950
    serial=serial+1
    local run=tostring(math.floor((os and os.clock and os.clock() or 0)*1000))
        .."_"..tostring(#json).."_"..tostring(serial)
    return {run=run,count=math.ceil(#encoded/size),bytes=#json,encoded=encoded,
        size=size,next_part=1,started=false,mode=mode,origin=origin or "manual"}
end
function M.pump(mod,job,budget)
    if type(job)~="table" or type(mod)~="table" then return false end
    if not job.started then
        job.started=true
        mod:info("SMARTLEARN|BEGIN|%s|%d|%d",job.run,job.count,job.bytes)
    end
    local max_parts=math.max(1,math.min(30000,math.floor(tonumber(budget) or 1)))
    local stop=math.min(job.count,job.next_part+max_parts-1)
    for i=job.next_part,stop do
        mod:info("SMARTLEARN|PART|%s|%d|%s",job.run,i,
            job.encoded:sub((i-1)*job.size+1,i*job.size))
    end
    job.next_part=stop+1
    if job.next_part>job.count then
        mod:info("SMARTLEARN|END|%s|%d",job.run,job.count)
        return true
    end
    return false
end
function M.abort(mod,job,reason)
    if job and job.started and mod and type(mod.info)=="function" then
        mod:info("SMARTLEARN|ABORT|%s|%s",job.run,tostring(reason or "interrupted"))
    end
end
function M.emit(mod,learning,mode)
    local job,err=M.prepare(mod,learning,mode,"manual")
    if not job then
        if mod and mod.warning then mod:warning("SMARTLEARN export failed: %s",tostring(err)) end
        return false
    end
    local done=M.pump(mod,job,job.count)
    if done and mod and mod.echo then
        mod:echo("SmartLearning export %s: %d czesci w console.log. Uruchom Eksportuj_SmartLearning.ps1.",job.mode,job.count)
    end
    return done
end

-- Pure serializers shared with the separate per-mission weapon-report stream.
M.encode_payload=encode
M.encode_base64=base64
return M
