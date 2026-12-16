-- Isolated native declaration graph and the production readers. This is not a
-- replay of a DMF request, native action conditions, or a server-side effect.
local load_template=assert(loadfile("validation/harness/test_native_ranged143.lua"))("specials143")
local reg=assert(loadfile(arg[2].."/native_template_registry.lua"))()
local function module(owner,file)
    return assert(loadfile(arg[1].."/mods/"..owner.."/scripts/mods/"..owner.."/"..file..".lua"))()
end
local E=module("SmartMelee","SmartMeleeWeaponExceptions")
local A=module("SmartAiming","SmartAimingNativeInput")
local sms={weapon_exceptions=E}
module("SmartMelee","SmartMeleeSpecialSemantics")(setmetatable({mod={_sms=sms},require=function()return {}end},{__index=_G}))
local function list(set)
    local result={}
    for k in pairs(set) do result[#result+1]=k end
    table.sort(result)
    return table.concat(result," ")
end
local function projection(wt,row)
    local inputs,targets,contacts,paths={}, {}, {}, {}
    local special={}
    for key,input in pairs(wt.action_inputs) do
        for _,step in ipairs(input.input_sequence or {}) do
            if type(step.input)=="string" and step.input:match("^weapon_extra_") then
                inputs[key.."="..step.input:sub(14)..(step.value==false and "-" or "+")]=true
                special[key]=true
            end
        end
    end
    local graph=E.native_profile146(wt)
    local roots,links=0,0
    local function count(name,key,root)
        if not special[key] then return end
        local a=assert(wt.actions[name],wt.name.." "..tostring(name))
        local label=assert(graph.specials[name],name)
        targets[name.."/"..a.kind]=true
        if row.classification=="PLAYER_MELEE" then paths[label]=true end
        if root then roots=roots+1 else links=links+1 end
    end
    local function ranged(source)
        local routes=A.native_special_routes25(wt,source)
        for _,r in ipairs(routes) do
            assert(r.start_settings==wt.actions[r.start_action] and r.contact_settings==wt.actions[r.contact_action])
            contacts[r.start_action..">"..r.contact_action]=true
        end
    end
    local melee=row.classification=="PLAYER_MELEE"
    if not melee then ranged("none") end
    for name,a in pairs(wt.actions) do
        count(name,a.start_input,true)
        for key,link in pairs(a.allowed_chain_actions or {}) do
            if link.action_name then count(link.action_name,key)
            else for _,edge in ipairs(link) do count(edge.action_name,key) end end
        end
        if not melee then ranged(name) end
    end
    local limit=""
    if melee then
        local slot={num_special_charges=0,special_active=false}
        local ws={template=wt,slot_component=slot}
        local state=sms.runtime_special_state(ws)
        if state.charge_gated then
            limit=string.format("%g",state.required)
            assert(not state.ready,wt.name)
            slot.num_special_charges=state.required
            assert(sms.runtime_special_state(ws).ready,wt.name)
            slot.num_special_charges=math.huge
            assert(not sms.runtime_special_state(ws).ready,wt.name)
        end
    end
    return table.concat({wt.name,wt.weapon_special_class or "",list(inputs),roots,links,list(targets),
        list(paths),list(contacts),limit},",")
end
local rows={}
for k,row in pairs(reg) do
    if row.classification=="PLAYER_MELEE" or row.classification=="PLAYER_RANGED" then
        rows[#rows+1]=projection(load_template(k,row,"special_lifecycle"),row)
    end
end
table.sort(rows)
print("template,special_class,extra_steps,root_count,chain_count,endpoints,melee_classes,ranged_contacts,activation_threshold")
for _,row in ipairs(rows) do print(row) end
