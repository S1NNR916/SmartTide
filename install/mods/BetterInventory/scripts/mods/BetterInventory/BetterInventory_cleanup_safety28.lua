-- NEXT28: proof and protection for the existing cleanup owners. No scheduler,
-- mutation owner, native hook or alternate backend endpoint is introduced here.
local Promise = require("scripts/foundation/utilities/promise")
local Native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local MasterItems = require("scripts/backend/master_items")
local Package108 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_profile_spawner_compatibility")
local Mastery63 = require("scripts/utilities/mastery")
local Safety = { max_batch = 12 }
local RECEIPTS = "_betterinventory_cleanup_receipts_next28"
local AUTO_FAVORITES = "_betterinventory_auto_favorites_next28"

-- OFFLINE37: explicit protective hold, not a second GodRoll grader.
-- No new-mark automatic disposal while exact replacement/fodder contracts
-- remain incomplete. Native manual discard is not hooked here.
local protected_marks37={
    chainsword_2h_p2_m1=true,
    combatsword_p4_m1=true,
    combatsword_p4_m2=true,
    crossbow_p1_m1=true,
    flamer_pistol_p1_m1=true,
    meltagun_p1_m1=true,
    maul_2h_p1_m1=true,
    combatsword_shield_p1_m1=true,
    combatsword_shield_p1_m2=true,
}
function Safety.protected_mark37(mark)
    return type(mark)~="string" or mark=="" or protected_marks37[mark]==true
end
function Safety.protected_item37(item)
    if type(item)~="table" then return "NATIVE_ITEM_IDENTITY_UNKNOWN37" end
    if rawget(item,'__original_gear_id') or rawget(item,'__temp_overrides') or item.synthetic_mastery then
        return 'PREVIEW_OR_SYNTHETIC108'
    end
    if item.slot_weapon_skin or item.attachments then
        local ok,view,known=pcall(function()
            return Package108.package_view108(item,MasterItems.get_cached())
        end)
        -- Never treat a presentation repair as authority for a delete.
        if not ok or not known or view~=item then return 'PHYSICAL_PACKAGE_IDENTITY_UNRESOLVED108' end
    end
    local kind=item.item_type
    if kind=="WEAPON_MELEE" or kind=="WEAPON_RANGED" then
        local mark=item.weapon_progression_template or item.weapon_template
        if Safety.protected_mark37(mark) or item.weapon_template~=nil and Safety.protected_mark37(item.weapon_template) then return "NEW_OR_UNKNOWN_MARK_DESTRUCTIVE_HOLD37" end
    elseif kind~="GADGET" then return "NATIVE_ITEM_TYPE_UNKNOWN37" end
end
local function reject(reason)
    return Promise.rejected({ code = "cleanup_unconfirmed", description = reason })
end
local function setting(mod, key)
    if not mod or type(mod.get) ~= "function" then return nil end
    local ok, value = pcall(mod.get, mod, key)
    return ok and value or nil
end
local function persist(mod, key, value, max_depth)
    if not mod or type(mod.set) ~= "function" then return false end
    local ok = pcall(mod.set, mod, key, value)
    local stored=ok and setting(mod,key)
    if type(stored)~="table" then return false end
    local function same(a,b,depth)
        if type(a)~=type(b) then return false end
        if type(a)~="table" then return a==b end
        if depth>(max_depth or 4) then return false end
        for k,v in pairs(a) do if not same(v,b[k],depth+1) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    return same(value,stored,0)
end
local function copy_map(source)
    local out = {}
    for key, value in pairs(type(source) == "table" and source or {}) do out[key] = value end
    return out
end

-- A prospective purchase is not an owned target Godroll. Its durable BUY
-- receipt binds the exact acquired UUID, source and target across restarts.
local receipt_states={PURCHASE_PENDING=true,PURCHASE_NOT_DISPATCHED=true,PURCHASE_ACK_UNCONFIRMED=true,PURCHASE_SETTLED=true,
    PURCHASE_UNCONFIRMED=true,PURCHASE_REJECTED_NATIVE=true,REJECTED=true,DEFERRED=true,TRANSIENT_FAILURE=true}
local function identity(v)
    return type(v)=='string' and v~='' and not v:find('[%c]')
end
-- A linked route describes only physical owned participants. The acquired UUID
-- is supplied exclusively by the native purchase receipt, never by the planner.
function Safety.linked_plan_valid72(p,old,retire)
    if type(p)~='table' or not identity(old) or not identity(retire) then return false end
    local function text(v) return identity(v) and #v<=240 end
    local function positive(v) return type(v)=='number' and v==v and v>0 and v<math.huge and v==math.floor(v) end
    local function dense(t,n)
        if type(t)~='table' or #t<1 or #t>n then return false end
        local count=0;for k in pairs(t) do if type(k)~='number' or k<1 or k>#t or k~=math.floor(k) then return false end;count=count+1 end
        return count==#t
    end
    if not text(p.family) or not text(p.acquire_template) or p.acquire_template==retire or not text(p.acquire_master)
        or not positive(p.acquire_power) or not positive(p.acquire_rarity) or p.acquire_rarity>5
        or not text(p.old_master) or not positive(p.old_power) or not positive(p.old_rarity) or p.old_rarity>5
        or not text(p.keeper) or not dense(p.steps,4) or not dense(p.coverage,5) then return false end
    local allowed={family=true,acquire_template=true,acquire_master=true,acquire_power=true,acquire_rarity=true,
        old_master=true,old_power=true,old_rarity=true,keeper=true,steps=true,coverage=true,
        route77=true,source_template77=true,source_master77=true,source_strict77=true,missing78=true,fallbacks80=true}
    for k in pairs(p) do if not allowed[k] then return false end end
    if p.route77~=nil and p.route77~=true then return false end
    if p.missing78~=nil and (p.missing78~=true or p.route77~=true) then return false end
    if p.fallbacks80~=nil and (not p.missing78 or not dense(p.fallbacks80,24) or #p.fallbacks80<2) then return false end
    local prospective=p.source_template77~=nil or p.source_master77~=nil or p.source_strict77~=nil
    if prospective and (p.route77~=true or not text(p.source_template77) or p.source_template77==p.acquire_template
        or not text(p.source_master77) or type(p.source_strict77)~='boolean') then return false end
    local ids,marks,covered={[old]=true},{[p.acquire_template]=true},{}
    local source,keeper_found=p.acquire_template,false
    for i,step in ipairs(p.steps) do
        if type(step)~='table' or not text(step.id) or ids[step.id] or not text(step.source) or not text(step.target)
            or step.source==step.target or (not p.route77 and step.source~=source)
            or marks[step.target] or not text(step.source_master) or not text(step.target_master)
            or not positive(step.power) or not positive(step.rarity) or step.rarity>5 then return false end
        if p.missing78 and i==1 then
            if step.source_non_strict78~=true or step.source~=p.acquire_template then return false end
        elseif step.source_non_strict78~=nil then return false end
        if p.missing78 and i>1 and (step.source==p.acquire_template or not marks[step.source]) then return false end
        local fields={id=true,source=true,target=true,source_master=true,target_master=true,power=true,rarity=true,source_non_strict78=true}
        for k in pairs(step) do if not fields[k] then return false end end
        ids[step.id]=true;marks[step.target]=true;source=step.target
        if step.id==p.keeper and step.target==retire then keeper_found=true end
    end
    if not keeper_found or (not p.route77 and (source~=retire or p.steps[#p.steps].id~=p.keeper)) then return false end
    if p.fallbacks80 then
        local first,last_id,found=p.steps[1],nil,false
        for _,w in ipairs(p.fallbacks80) do
            if type(w)~='table' or not text(w.id) or not text(w.master) or not positive(w.power)
                or not positive(w.rarity) or w.rarity>5 or last_id and last_id>=w.id
                or (w.id~=first.id and ids[w.id]) then return false end
            for k in pairs(w) do if k~='id' and k~='master' and k~='power' and k~='rarity' then return false end end
            if w.id==first.id then
                if w.master~=first.source_master or w.power~=first.power or w.rarity~=first.rarity then return false end
                found=true
            end
            last_id=w.id
        end
        if not found then return false end
    end
    local last
    for _,mk in ipairs(p.coverage) do
        if not text(mk) or covered[mk] or last and last>=mk then return false end
        covered[mk]=true;last=mk
    end
    if not covered[p.acquire_template] or (prospective and p.source_strict77 and not covered[p.source_template77]) then return false end
    for _,step in ipairs(p.steps) do if not covered[step.source] then return false end end
    return true
end
function Safety.linked_contains72(plan,id)
    if type(plan)~='table' or type(plan.steps)~='table' then return false end
    for _,step in ipairs(plan.steps) do if type(step)=='table' and step.id==id then return true end end
    if type(plan.fallbacks80)=='table' then
        for _,w in ipairs(plan.fallbacks80) do if type(w)=='table' and w.id==id then return true end end
    end
    return false
end
-- Use the same DMF settings persistence/readback boundary as selected economic
-- routes. A failed flush must not authorize any dependent native mutation.
-- OFF105: the private rotation journal has a versioned, lossless SJSON
-- transport. Only the envelope reaches DMF; native and other mod settings
-- remain untouched. Numeric keys, booleans, empty tables and all finite
-- Lua numbers survive exactly. The Lua data model has no empty array/map tag.
local rotation_key105='_automatic_curio_rotation_history'
local rotation_codec105='BI_ROTATION_TYPED_V1'
local rotation_bytes105=8*1024*1024
function Safety.same105(a,b)
    if type(a)~=type(b) then return false end
    if type(a)=='table' then return table.equals(a,b) end
    return a==b
end
function Safety.rotation_encode105(root)
    local ok,result=pcall(function()
        local out,active={},{};local bytes,nodes=0,0
        local function emit(s)
            bytes=bytes+#s;if bytes>rotation_bytes105 then error('SIZE') end
            out[#out+1]=s
        end
        local function atom(tag,s) emit(tag..tostring(#s)..':'..s) end
        local function value(v,depth)
            nodes=nodes+1;if depth>24 or nodes>300000 then error('BOUND') end
            local kind=type(v)
            if kind=='string' then
                atom('S',(v:gsub('[^A-Za-z0-9_./%-]',function(c)return string.format('%%%02X',string.byte(c)) end)))
            elseif kind=='number' then
                if v~=v or v==math.huge or v==-math.huge then error('NUMBER') end
                local text=string.format('%.17g',v)
                if tonumber(text)~=v then error('NUMBER_ROUNDTRIP') end
                atom('N',text)
            elseif kind=='boolean' then emit(v and 'B1' or 'B0')
            elseif kind=='table' then
                if active[v] or getmetatable(v)~=nil then error('TABLE') end
                active[v]=true
                local keys={}
                for k in pairs(v) do
                    if type(k)~='string' and type(k)~='number' then error('KEY') end
                    if #keys>=300000 then error('BOUND') end
                    keys[#keys+1]=k
                end
                table.sort(keys,function(a,b)
                    if type(a)~=type(b) then return type(a)<type(b) end
                    return a<b
                end)
                emit('T'..tostring(#keys)..':')
                for _,k in ipairs(keys) do value(k,depth+1);value(v[k],depth+1) end
                active[v]=nil
            else error('TYPE') end
        end
        if type(root)~='table' then error('ROOT') end
        value(root,0)
        return {codec105=rotation_codec105,payload105=table.concat(out)}
    end)
    if ok then return result end
    return nil,'ROTATION_CODEC_ENCODE_FAILED105'
end
function Safety.rotation_decode105(raw)
    if raw==nil then return true,nil end
    if type(raw)~='table' then return false,nil,'ROTATION_STORAGE_TYPE105' end
    if raw.codec105==nil and raw.payload105==nil then return true,raw end
    if raw.codec105~=rotation_codec105 or type(raw.payload105)~='string'
        or #raw.payload105>rotation_bytes105 then return false,nil,'ROTATION_CODEC_HEADER105' end
    for k in pairs(raw) do if k~='codec105' and k~='payload105' then return false,nil,'ROTATION_CODEC_FIELDS105' end end
    local ok,root=pcall(function()
        local text,pos,nodes=raw.payload105,1,0
        local function count()
            local stop=text:find(':',pos,true)
            if not stop or stop-pos>8 or stop==pos then error('LENGTH') end
            local digits=text:sub(pos,stop-1)
            if not digits:match('^%d+$') or #digits>1 and digits:sub(1,1)=='0' then error('LENGTH') end
            pos=stop+1;return tonumber(digits)
        end
        local function value(depth)
            nodes=nodes+1;if depth>24 or nodes>300000 or pos>#text then error('BOUND') end
            local tag=text:sub(pos,pos);pos=pos+1
            if tag=='B' then
                local bit=text:sub(pos,pos);pos=pos+1
                if bit~='0' and bit~='1' then error('BOOLEAN') end
                return bit=='1'
            elseif tag=='T' then
                local n=count();if n>300000 or n*2>300000-nodes then error('BOUND') end
                local result={}
                for _=1,n do
                    local k=value(depth+1)
                    if type(k)~='string' and type(k)~='number' or result[k]~=nil then error('KEY') end
                    result[k]=value(depth+1)
                end
                return result
            elseif tag=='S' or tag=='N' then
                local n=count();if n>#text-pos+1 then error('LENGTH') end
                local field=text:sub(pos,pos+n-1);pos=pos+n
                if tag=='N' then
                    local v=tonumber(field)
                    if not v or v~=v or v==math.huge or v==-math.huge or string.format('%.17g',v)~=field then error('NUMBER') end
                    return v
                end
                local remainder=field:gsub('%%[0-9A-F][0-9A-F]','')
                if remainder:find('[^A-Za-z0-9_./%-]') then error('STRING') end
                local decoded=field:gsub('%%([0-9A-F][0-9A-F])',function(h)return string.char(tonumber(h,16)) end)
                -- Reject noncanonical escaping; no alternate wire spelling.
                if (decoded:gsub('[^A-Za-z0-9_./%-]',function(c)return string.format('%%%02X',string.byte(c)) end))~=field then error('STRING') end
                return decoded
            end
            error('TAG')
        end
        local result=value(0)
        if type(result)~='table' or pos~=#text+1 then error('TRAILING') end
        return result
    end)
    if ok then return true,root end
    return false,nil,'ROTATION_CODEC_DECODE_FAILED105'
end
-- All project-owned readers use the same representation boundary. Raw DMF
-- observation may still use the envelope identity as its cheap cache key.
function Safety.rotation_read105(mod,disk)
    local ok,raw
    if disk then ok,raw=pcall(Application.user_setting,'mods_settings',mod:get_name(),rotation_key105)
    else ok,raw=pcall(mod.get,mod,rotation_key105) end
    if not ok then return false,nil,'ROTATION_READ_FAILED105' end
    local memo=mod._bi_rotation_cache105
    if type(raw)=='table' and raw.codec105==rotation_codec105 and type(raw.payload105)=='string'
        and memo and memo.payload==raw.payload105 then
        local fields=0;for _ in pairs(raw) do fields=fields+1 end
        if fields==2 then return true,table.clone(memo.root),raw end
    end
    local valid,root,why=Safety.rotation_decode105(raw)
    if not valid then return false,nil,why end
    -- One bounded private cache; callers always get their own logical copy.
    if type(raw)=='table' and raw.codec105==rotation_codec105 and #raw.payload105<=512*1024 then
        mod._bi_rotation_cache105={payload=raw.payload105,root=table.clone(root)}
    elseif not disk then mod._bi_rotation_cache105=nil end
    return true,root,raw
end
function Safety.rotation_write105(mod,root)
    local read,prior=Safety.rotation_read105(mod)
    local saved,account=Safety.journal_scope84()
    if not read or not saved or not account or type(prior)~='table' or type(prior.accounts)~='table'
        or type(root)~='table' or type(root.accounts)~='table' then return false,'ROTATION_PREIMAGE_UNKNOWN105' end
    -- Preserve every foreign account and root metadata byte-equivalently in
    -- logical form. No sanitizer/eviction may silently change another account.
    for k,v in pairs(prior.accounts) do if k~=account and not Safety.same105(v,root.accounts[k]) then return false,'ROTATION_FOREIGN_ACCOUNT_CHANGED105' end end
    for k in pairs(root.accounts) do if k~=account and prior.accounts[k]==nil then return false,'ROTATION_FOREIGN_ACCOUNT_CHANGED105' end end
    for k,v in pairs(prior) do if k~='accounts' and k~='schema_version' and not Safety.same105(v,root[k]) then return false,'ROTATION_METADATA_CHANGED105' end end
    for k in pairs(root) do if k~='accounts' and k~='schema_version' and prior[k]==nil then return false,'ROTATION_METADATA_CHANGED105' end end
    local valid,known=Safety.validate_journal84(root,saved,account)
    if not valid or not known then return false,'ROTATION_TARGET_INVALID105' end
    local wire,why=Safety.rotation_encode105(root)
    if not wire then return false,why end
    local decoded,roundtrip=Safety.rotation_decode105(wire)
    if not decoded or not Safety.same105(roundtrip,root) then return false,'ROTATION_CODEC_ROUNDTRIP_FAILED105' end
    local wrote,result=pcall(mod.set,mod,rotation_key105,wire,false)
    if not wrote or result==false then return false,'ROTATION_DMF_SET_FAILED105' end
    local observed,local_wire=pcall(mod.get,mod,rotation_key105)
    if not observed or not Safety.same105(local_wire,wire) then return false,'ROTATION_DMF_READBACK_FAILED105' end
    if #wire.payload105<=512*1024 then
        mod._bi_rotation_cache105={payload=wire.payload105,root=roundtrip}
    else mod._bi_rotation_cache105=nil end
    return true
end
-- Check the complete logical root AND the exact transport representation
-- when encoded. Do not equate an approximate number or a missing key.
function Safety.rotation_persisted105(mod,expected)
    local read,local_root,wire=Safety.rotation_read105(mod)
    if not read or type(expected)~='table' or not Safety.same105(local_root,expected) then return false end
    -- Exact wire equality plus the already validated logical decode is also
    -- exact disk logical equality. Avoid a second full parser pass.
    local saved,actual=pcall(Application.user_setting,'mods_settings',mod:get_name(),rotation_key105)
    return saved and Safety.same105(wire,actual)
end
function Safety.rotation_flush105(mod,expected)
    local read,root,wire=Safety.rotation_read105(mod)
    if not read or type(root)~='table' or not Safety.same105(root,expected) then return false,'ROTATION_LOCAL_PREIMAGE_CHANGED105' end
    if wire.codec105~=rotation_codec105 then
        local ok,why=Safety.rotation_write105(mod,expected)
        if not ok then return false,why end
    end
    local dmf=get_mod('DMF')
    if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false,'ROTATION_SAVE_PORT_MISSING105' end
    local ok=pcall(dmf.save_unsaved_settings_to_file)
    if not ok then return false,'ROTATION_SAVE_EXCEPTION105' end
    if not Safety.rotation_persisted105(mod,expected) then
        -- Bounded first mismatch classification, no account/offer values or
        -- journal contents in telemetry. Only fixed transport field names.
        local got,actual=pcall(Application.user_setting,'mods_settings',mod:get_name(),rotation_key105)
        local field=not got and 'READ_EXCEPTION' or type(actual)~='table' and ('ROOT_EXPECTED_TABLE_ACTUAL_'..type(actual))
            or actual.codec105~=rotation_codec105 and ('codec105_EXPECTED_STRING_ACTUAL_'..type(actual.codec105))
            or ('payload105_EXPECTED_STRING_ACTUAL_'..type(actual.payload105))
        return false,'ROTATION_NATIVE_READBACK_MISMATCH105:'..field
    end
    return true
end

function Safety.setting_persisted89(mod,key,expected)
    if key==rotation_key105 then return Safety.rotation_persisted105(mod,expected) end
    if type(expected)~='table' then return false end
    local ok,same=pcall(function()
        local actual=Application.user_setting('mods_settings',mod:get_name(),key)
        return type(actual)=='table' and table.equals(actual,expected)
    end)
    return ok and same==true
end
function Safety.flush_setting72(mod,key,expected,menu89)
    if menu89 then
        if not menu89.valid() then return false end
        if Safety.setting_persisted89(mod,key,expected) then return true end
        if not menu89.begin_mutation88('DURABLE_JOURNAL_FLUSH89') then return false end
    end
    if key==rotation_key105 then return Safety.rotation_flush105(mod,expected) end
    local dmf=get_mod('DMF')
    if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' or type(expected)~='table' then return false end
    local ok,verified=pcall(function()
        dmf.save_unsaved_settings_to_file()
        local actual=Application.user_setting('mods_settings',mod:get_name(),key)
        return type(actual)=='table' and table.equals(actual,expected)
    end)
    return ok and verified==true
end

function Safety.crafting_item_ack_owner83(result,gear_id,owner)
    local items=type(result)=='table' and result.items
    local item=type(items)=='table' and #items==1 and items[1]
    local raw=type(item)=='table' and item.gear
    if type(raw)~='table' or tostring(raw.characterId or raw.character_id or '')~=owner then return false end
    local item_id=item.gear_id or item.gearId or item.uuid
    local raw_id=raw.gear_id or raw.gearId or raw.uuid
    if (raw_id or item_id)~=gear_id or item_id and item_id~=gear_id then return false end
    for key in pairs(items) do if key~=1 then return false end end
    return true
end
-- Preserve the exact paid quote and its native wallet scopes alongside
-- the physical route, rather than relying on a transient selected offer.
local function progression_quote_valid72(r)
    local q,cost,scopes=r.progression_quote72,r.progression_preparation61,r.progression_wallet_scope72
    if q==nil and cost==nil and scopes==nil then return r.progression_link72==nil end
    if type(q)~='table' or type(cost)~='table' or type(scopes)~='table' then return false end
    local function finite(v) return type(v)=='number' and v==v and v>=0 and v<math.huge end
    if not finite(q.expected_xp) or q.expected_xp<=0 or not finite(q.minimum) or q.minimum<1 or q.minimum>5
        or q.minimum~=math.floor(q.minimum) or not finite(q.price) or q.price~=math.floor(q.price)
        or (q.currency~='credits' and q.currency~='marks')
        or q.policy~=(r.progression_wave61=='MASTERY_LEVEL_20' and 'RESERVE_STANDARD' or 'RESERVE_MASTERY_POWER_CAP') then return false end
    for k in pairs(q) do if k~='expected_xp' and k~='minimum' and k~='price' and k~='currency' and k~='policy' then return false end end
    for k,v in pairs(cost) do if (k~='credits' and k~='plasteel' and k~='diamantine') or not finite(v) then return false end end
    for _,k in ipairs({'credits','plasteel','diamantine'}) do if not finite(cost[k]) or not scopes[k] then return false end end
    if not scopes[q.currency] then return false end
    for k,v in pairs(scopes) do
        if (k~='credits' and k~='plasteel' and k~='diamantine' and k~='marks') or (v~='account' and v~=r.character_id) then return false end
    end
    return true
end
function Safety.terminal_plan_valid94(r)
    local w=r.progression_terminal94
    if w==nil then return true end
    local p=type(w)=='table' and w.plan
    local route=type(p)=='table' and p.progression61
    local proof=type(p)=='table' and p.extraction61
    if type(p)~='table' or type(route)~='table' or type(proof)~='table'
        or (w.state~='REMOVE_PENDING' and w.state~='COMPLETE') or not identity(w.account)
        or w.save_account~=r.progression_save61 or (type(w.env)~='string' and w.env~=false)
        or r.status~='PURCHASE_SETTLED' or r.progression_settled61~=true
        or not identity(r.intent) or not identity(r.native_transaction_id)
        or p.owner~=r.character_id or p.old~=r.progression_old61 or p.save_account38~=w.save_account
        or type(r.gear_ids)~='table' or #r.gear_ids~=1
        or p.new~=(r.progression_link72 and r.progression_link72.keeper or r.gear_ids[1])
        or route.intent~=r.intent or route.pattern~=r.progression_pattern61
        or route.template~=r.progression_template61 or route.wave~=r.progression_wave61
        or route.transaction79 and route.transaction79~=r.native_transaction_id
        or (route.linked72~=nil)~=(r.progression_link72~=nil)
        or route.linked72 and (route.acquired72~=r.gear_ids[1] or not table.equals(route.linked72,r.progression_link72))
        or proof.owner~=p.owner or proof.gear~=p.old or proof.pattern~=route.pattern
        or proof.keeper79 and proof.keeper79~=p.new or proof.intent79 and proof.intent79~=r.intent
        or proof.transaction79 and proof.transaction79~=r.native_transaction_id then return false end
    local function finite(v)return type(v)=='number' and v==v and v>=0 and v<math.huge end
    return finite(proof.before) and finite(proof.amount) and proof.amount>0 and finite(proof.after)
        and proof.after>=proof.before+proof.amount and finite(proof.claimed_level)
        and proof.claimed_level==math.floor(proof.claimed_level) and finite(proof.power_cap63)
end
-- In-process exact transitions complement the existing durable purchase and
-- migration records. Never retain a whole old root or a native object graph.
function Safety.terminal_attempts94(mod)
    return mod:persistent_table('betterinventory_terminal_transitions94')
end
function Safety.migration_attempts94(mod)
    return mod:persistent_table('betterinventory_migration_removals94')
end
function Safety.reconcile_migration_removals94(mod,local_root)
    local attempts=Safety.migration_attempts94(mod)
    if not next(attempts) then return true end
    local saved,account=Safety.journal_scope84()
    if not saved or not account then return false end
    local ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_migration32')
    if not ok or type(local_root)~='table' or type(disk)~='table' or not table.equals(local_root,disk) then return false end
    for id,w in pairs(attempts) do
        if w.account==account and w.saved==saved and w.env==(rawget(_G,'BACKEND_ENV') or false) then
            local actual=local_root[id]
            if not w.entered or actual~=nil and not table.equals(actual,w.plan) then return false end
            attempts[id]=nil
        end
    end
    return true
end
function Safety.has_terminal_attempt94(mod,account,saved)
    local env=rawget(_G,'BACKEND_ENV') or false
    for _,w in pairs(Safety.terminal_attempts94(mod)) do
        if w.account==account and w.saved==saved and w.env==env then return true end
    end
    return false
end
function Safety.reconcile_terminal_attempts94(mod,entry,account,saved,history,migrations)
    local attempts=Safety.terminal_attempts94(mod)
    if not Safety.has_terminal_attempt94(mod,account,saved) then return true end
    if not Safety.rotation_persisted105(mod,history) then return false end
    local migration_checked=false
    for old,w in pairs(attempts) do
        if w.account==account and w.saved==saved and w.env==(rawget(_G,'BACKEND_ENV') or false) then
            local row=entry.offer_receipts[w.key]
            local migration_ok=w.kind=='RECEIPT'
            if not migration_ok then
                if not migration_checked then
                    local read_m,actual=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_migration32')
                    if not read_m or type(migrations)~='table' or type(actual)~='table' or not table.equals(migrations,actual) then return false end
                    migration_checked=true
                end
                migration_ok=w.kind=='PREPARE' and type(migrations[old])=='table' and table.equals(migrations[old],w.plan)
                    or w.kind=='FINISH' and migrations[old]==nil
            end
            if not w.entered or not migration_ok or type(row)~='table'
                or not (table.equals(row,w.prior) or table.equals(row,w.target)) then return false end
            if w.kind=='RECEIPT' and table.equals(row,w.target) then
                local session=mod:persistent_table('receipt_dispatch84',{})
                if session[account] and session[account][w.key]==row.intent then
                    session[account][w.key]=nil;session._revision84=(session._revision84 or 0)+1
                end
            end
            attempts[old]=nil
        end
    end
    return true
end
local function receipt_valid(key,r)
    if not identity(key) or #key>240 or type(r)~='table' or not receipt_states[r.status] then return false end
    for _,field in ipairs({'policy_version','intent','offer_id','character_id','store','store_catalogue','offer_fingerprint',
        'native_transaction_id','source_template37','target_template37','family37','save_account37','acquisition_reason38','old_keeper38',
        'purchase_kind68','source_master68','source_template68','target_template68','save_account68',
        'progression_old61','progression_pattern61','progression_template61','progression_wave61','progression_save61'}) do
        if r[field]~=nil and not identity(r[field]) then return false end
    end
    for _,field in ipairs({'rotation','native_valid_from_ms','native_valid_to_ms','updated_at_ms'}) do
        local v=r[field];if v~=nil and (type(v)~='number' or v~=v or v<0 or v==math.huge or v~=math.floor(v)) then return false end
    end
    for _,field in ipairs({'prospective37','source_strict38','progression_settled61'}) do
        if r[field]~=nil and type(r[field])~='boolean' then return false end
    end
    -- Old PURCHASE_PENDING rows have no phase and remain ambiguous. Only
    -- rows emitted by the new protocol carry an explicit exact phase.
    if r.dispatch105~=nil then
        if r.dispatch105~='PREPARED' and r.dispatch105~='ENTERED' and r.dispatch105~='NOT_DISPATCHED' then return false end
        if not identity(r.attempt105) or not r.attempt105:match('^%d+_%d+$') or not identity(r.intent) or not identity(r.offer_id)
            or not identity(r.character_id) or not identity(r.offer_fingerprint) or not identity(r.save_account68)
            or type(r.rotation)~='number' or r.rotation<=0
            or r.intent~='I105_'..r.offer_fingerprint..'_'..r.attempt105 then return false end
        if r.dispatch105=='PREPARED' and (r.status~='PURCHASE_PENDING' or r.reason~='LOCAL_PREPARED105') then return false end
        if r.dispatch105=='NOT_DISPATCHED' and r.status~='PURCHASE_NOT_DISPATCHED' then return false end
        if r.dispatch105=='ENTERED' and (r.status~='PURCHASE_PENDING' and r.status~='PURCHASE_ACK_UNCONFIRMED'
            and r.status~='PURCHASE_UNCONFIRMED' and r.status~='PURCHASE_SETTLED' and r.status~='PURCHASE_REJECTED_NATIVE'
            or r.status=='PURCHASE_PENDING' and r.reason~='POST_WILL_DISPATCH') then return false end
        if r.dispatch105~='ENTERED' and (r.native_transaction_id~=nil or type(r.gear_ids)~='table' or next(r.gear_ids)~=nil) then return false end
    elseif r.attempt105~=nil or r.status=='PURCHASE_NOT_DISPATCHED' then return false end
    if r.wallet112~=nil then
        local w=r.wallet112
        if type(w)~='table' or w.version~=1 or not r.dispatch105 or not identity(w.owner)
            or not identity(w.scope) or (w.scope~='account' and (w.scope~=r.character_id or w.owner~=r.character_id))
            or (w.currency~='credits' and w.currency~='marks')
            or w.currency~=(r.store=='mark' and 'marks' or r.store=='credit' and 'credits' or '')
            or not identity(w.transaction) then return false end
        for _,field in ipairs({'quote','sequence'}) do
            local v=w[field];if type(v)~='number' or v~=v or v<0 or v==math.huge or v%1~=0 then return false end
        end
        if w.quote<=0 then return false end
    end
    local ids=r.gear_ids
    if ids~=nil then
        if type(ids)~='table' or #ids>12 then return false end
        local seen,count={},0
        for k,id in pairs(ids) do
            if type(k)~='number' or k<1 or k>#ids or k~=math.floor(k) or not identity(id) or seen[id] then return false end
            seen[id]=true;count=count+1
        end
        if count~=#ids then return false end
    end
    if r.prospective37==true and (r.status=='PURCHASE_PENDING' or r.status=='PURCHASE_UNCONFIRMED' or r.status=='PURCHASE_ACK_UNCONFIRMED' or r.status=='PURCHASE_SETTLED') then
        if not identity(r.character_id) or not identity(r.source_template37) or not identity(r.target_template37)
            or not identity(r.family37) or not identity(r.save_account37) or not identity(r.offer_id) then return false end
    end
    if r.progression_old61~=nil then
        if not identity(r.progression_pattern61) or not identity(r.progression_template61)
            or not identity(r.progression_wave61) or not identity(r.progression_save61)
            or not identity(r.character_id) or not identity(r.offer_id) then return false end
        if r.status=='PURCHASE_SETTLED' and (not ids or #ids~=1 or ids[1]==r.progression_old61) then return false end
        if not progression_quote_valid72(r) then return false end
        if r.progression_link72~=nil then
            local p=r.progression_link72
            if not Safety.linked_plan_valid72(p,r.progression_old61,r.progression_template61)
                or r.target_template68~=p.acquire_template then return false end
            if p.missing78 and r.acquisition_reason38~='missing_mk' then return false end
            if p.source_template77 then
                if r.prospective37~=true or r.source_template68~=p.source_template77 or r.source_master68~=p.source_master77
                    or r.source_template37~=p.source_template77 or r.target_template37~=p.acquire_template
                    or r.family37~=p.family or (r.source_strict38==true)~=p.source_strict77
                    or r.save_account37~=r.progression_save61 then return false end
            elseif r.prospective37==true or r.source_template68~=p.acquire_template or r.source_master68~=p.acquire_master then return false end
            for _,id in ipairs(ids or {}) do if id==r.progression_old61 or Safety.linked_contains72(r.progression_link72,id) then return false end end
        end
        if not Safety.terminal_plan_valid94(r) then return false end
    elseif r.progression_link72 or r.progression_quote72 or r.progression_preparation61 or r.progression_wallet_scope72 or r.progression_pattern61 or r.progression_template61 or r.progression_wave61 or r.progression_save61
        or r.progression_settled61 or r.progression_terminal94 then return false end
    return true
end
-- This is a read-only admission check. A missing journal is indistinguishable
-- from a lost journal in DMF:get; never synthesize a first-use proof.
-- The private receipt setting is replaced (deep-cloned) by DMFMod:set.
-- Only this observation path borrows that exact raw object; mutation callers
-- keep the original cloned journal_status42 interface.
function Safety.journal_scope84()
    -- An account journal is readable in authenticated character selection;
    -- a live local player (and consequently a native peer) is not required.
    return Native85.account_scope85()
end
function Safety.validate_journal84(history,save_account,account)
    if not account or not save_account or account=='default' or save_account=='default' then
        return nil,false,history==nil and 'ACCOUNT_UNKNOWN_NO_JOURNAL' or 'ACCOUNT_UNKNOWN'
    end
    if history==nil then return nil,false,'ABSENT_UNINITIALIZED_OR_LOST' end
    if type(history)~='table' or type(history.accounts)~='table' then return nil,false,'INVALID_SCHEMA' end
    local schema=history.schema_version
    if schema~=nil and (type(schema)~='number' or schema~=math.floor(schema) or schema<1 or schema>4) then return nil,false,'INVALID_SCHEMA_VERSION' end
    -- Check other account records structurally too: a later write persists the
    -- whole root, and must not silently erase malformed foreign receipts.
    for key,entry in pairs(history.accounts) do
        if not identity(key) or type(entry)~='table' or (entry.offer_receipts~=nil and type(entry.offer_receipts)~='table') then return nil,false,'INVALID_SCHEMA' end
        if schema==4 and entry.offer_receipts==nil then return nil,false,'RECEIPT_MAP_MISSING' end
        for rk,r in pairs(entry.offer_receipts or {}) do
            if not receipt_valid(rk,r) or r.progression_terminal94 and r.progression_terminal94.account~=key then return nil,false,'INVALID_RECEIPT_ENTRY' end
        end
    end
    local entry=history.accounts[account]
    if not entry then return nil,false,'ACCOUNT_ENTRY_ABSENT' end
    if entry.offer_receipts==nil and not (schema and schema<4) then return nil,false,'RECEIPT_MAP_MISSING' end
    return entry,true,'KNOWN_VALID',save_account,account,history
end
function Safety.journal_status42(mod)
    if not mod or type(mod.get)~='function' then return nil,false,'READ_ERROR' end
    local save_account,account=Safety.journal_scope84()
    if not save_account or not account then return nil,false,'ACCOUNT_UNKNOWN' end
    local read,history,why=Safety.rotation_read105(mod)
    if not read then return nil,false,why or 'READ_ERROR' end
    return Safety.validate_journal84(history,save_account,account)
end
function Safety.progression_receipt_pending61(receipt,migrations,mod)
    local id=receipt.progression_old61
    if not id then return false end
    if receipt.progression_settled61~=true then return true end
    if mod and (Safety.terminal_attempts94(mod)[id] or Safety.migration_attempts94(mod)[id]) then return true end
    if receipt.progression_terminal94 and (receipt.progression_terminal94.state~='COMPLETE' or not mod) then return true end
    -- The purchase journal is committed first. Keep the receipt and its
    -- participants fenced until the migration journal has cleared as well.
    return migrations~=nil and (type(migrations)~='table' or migrations[id]~=nil)
end

-- Only a settled native purchase bound to the exact obsolete item can grant
-- the narrow sub300 exception. Live canonical Mk and XP are checked by Lifecycle.
function Safety.progression_links61(mod,terminal_old79)
    local entry,known,reason,save_account,account,history=Safety.journal_status42(mod)
    if known~=true then return nil,reason end
    local migrations=mod:get('_betterinventory_migration32')
    if migrations~=nil and type(migrations)~='table' then return nil,'PROGRESSION_MIGRATION_JOURNAL_INVALID61' end
    if not Safety.reconcile_terminal_attempts94(mod,entry,account,save_account,history,migrations)
        or not Safety.reconcile_migration_removals94(mod,migrations) then return nil,'MIGRATION_TERMINAL_TRANSITION_UNKNOWN94' end
    local out,participants={},{}
    for _,r in pairs(entry.offer_receipts or {}) do
        if r.status=='PURCHASE_SETTLED' and r.progression_old61
            and (Safety.progression_receipt_pending61(r,migrations,mod) or r.progression_old61==terminal_old79) then
            if r.progression_save61~=save_account or r.progression_terminal94 and
                (r.progression_terminal94.account~=account or r.progression_terminal94.env~=(rawget(_G,'BACKEND_ENV') or false))
                then return nil,'PROGRESSION_RECEIPT_OWNER_UNKNOWN61' end
            local old,acquired=r.progression_old61,r.gear_ids[1]
            local linked=r.progression_link72
            local new=linked and linked.keeper or acquired
            local ids={old,acquired}
            if linked then
                if not identity(r.intent) or not identity(r.native_transaction_id) then return nil,'LINKED_RECEIPT_IDENTITY_UNKNOWN72' end
                for _,step in ipairs(linked.steps) do ids[#ids+1]=step.id end
                for _,w in ipairs(linked.fallbacks80 or {}) do if w.id~=linked.steps[1].id then ids[#ids+1]=w.id end end
            end
            for _,id in ipairs(ids) do
                if participants[id] then return nil,'PROGRESSION_RECEIPT_CONFLICT61' end
                participants[id]=true
            end
            out[old]={old=old,new=new,acquired=acquired,linked72=linked,owner=r.character_id,pattern=r.progression_pattern61,
                template=r.progression_template61,wave=r.progression_wave61,intent=r.intent,
                quote72=r.progression_quote72,preparation72=r.progression_preparation61,wallet_scope72=r.progression_wallet_scope72,
                offer_id=r.offer_id,store=r.store,store_catalogue=r.store_catalogue,rotation=r.rotation,
                native_transaction_id=r.native_transaction_id,offer_fingerprint=r.offer_fingerprint,terminal94=r.progression_terminal94~=nil and r.progression_terminal94.state~='COMPLETE' or nil}
        end
    end
    return out
end
-- A settled purchase is not a settled replacement. Until the existing
-- migration/XP owner completes it, both exact UUIDs are reserved.
function Safety.progression_role71(links,owner,id)
    if type(links)~='table' then return nil end
    for old,link in pairs(links) do
        if old==id or link.new==id or link.acquired==id or Safety.linked_contains72(link.linked72,id) then
            if link.owner~=owner then return 'OWNER_CONFLICT',link end
            if link.terminal94 then return 'TERMINAL',link end
            if old==id then return 'OBSOLETE',link end
            if link.new==id or link.acquired==id then return 'KEEPER',link end
            return 'PARTICIPANT',link
        end
    end
    return 'UNBOUND'
end
function Safety.prospective_plans41(mod,target_id,target_item)
    local entry,known,reason,save_account=Safety.journal_status42(mod)
    if known~=true then return {},false,reason end
    local result,identities={},{}
    local fields={'character_id','source_template37','target_template37','family37','old_keeper38',
        'offer_id','intent','native_transaction_id','offer_fingerprint','rotation','store','store_catalogue',
        'native_valid_from_ms','native_valid_to_ms','policy_version','save_account37'}
    local function same_intent(a,b)
        if not a then return false end
        for _,field in ipairs(fields) do if a[field]~=b[field] then return false end end
        return (a.source_strict38==true)==(b.source_strict38==true)
            and (a.acquisition_reason38 or 'missing_mk')==(b.acquisition_reason38 or 'missing_mk')
    end
    for _,receipt in pairs(entry.offer_receipts or {}) do
        local unrelated=false
        -- An exact physical target can exclude a known disjoint prospective
        -- Mk plan. Whole-plan callers still require complete plan identity.
        if target_id and type(target_item)=='table' and receipt.prospective37==true then
            local involved=receipt.old_keeper38==target_id or receipt.progression_old61==target_id
                or receipt.progression_link72 and receipt.progression_link72.keeper==target_id
                or Safety.linked_contains72(receipt.progression_link72,target_id)
            for _,id in ipairs(receipt.gear_ids or {}) do if id==target_id then involved=true end end
            if not involved then
                local family=receipt.family37
                local source,target=receipt.source_template37,receipt.target_template37
                local known=type(family)=='string' and type(source)=='string' and type(target)=='string'
                    and source:gsub('_m%d+$','')==family and target:gsub('_m%d+$','')==family
                if known then
                    if target_item.item_type=='GADGET' then unrelated=true
                    elseif (target_item.item_type=='WEAPON_MELEE' or target_item.item_type=='WEAPON_RANGED')
                        and type(target_item.weapon_template)=='string' then
                        unrelated=target_item.weapon_template:gsub('_m%d+$','')~=family
                    end
                end
            end
        end
        if not unrelated then
        if receipt.prospective37==true and (receipt.status=='PURCHASE_PENDING' or receipt.status=='PURCHASE_UNCONFIRMED') then
            -- No exact acquired UUID: cannot prove that a cleanup target is unrelated.
            return {},false,'PROSPECTIVE_PURCHASE_PENDING_UNBOUND'
        end
        if type(receipt)=='table' and receipt.prospective37==true
            and (receipt.status=='PURCHASE_SETTLED' or receipt.status=='PURCHASE_ACK_UNCONFIRMED')
            and (receipt.save_account37~=save_account or type(receipt.gear_ids)~='table' or #receipt.gear_ids~=1
                or type(receipt.gear_ids[1])~='string' or type(receipt.character_id)~='string'
                or type(receipt.source_template37)~='string' or type(receipt.target_template37)~='string'
                or type(receipt.family37)~='string') then return {},false,'RECEIPT_IDENTITY_INVALID' end
        if type(receipt)=='table' and receipt.prospective37==true and receipt.save_account37==save_account
            and (receipt.status=='PURCHASE_SETTLED' or receipt.status=='PURCHASE_ACK_UNCONFIRMED')
            and type(receipt.gear_ids)=='table' and #receipt.gear_ids==1 and type(receipt.gear_ids[1])=='string'
            and type(receipt.character_id)=='string' and type(receipt.source_template37)=='string'
            and type(receipt.target_template37)=='string' and type(receipt.family37)=='string' then
            local id=receipt.gear_ids[1]
            local prior=result[id]
            if prior and (prior.conflict or not same_intent(identities[id],receipt)) then
                result[id]={conflict=true}
            elseif not prior then
                identities[id]=receipt
                result[id]={character_id=receipt.character_id,weapon_template=receipt.source_template37,
                    replacement_target_template=receipt.target_template37,weapon_family=receipt.family37,
                    source_strict37=receipt.source_strict38==true,acquisition_reason=receipt.acquisition_reason38 or 'missing_mk',
                    replacement_target_gear_id=receipt.old_keeper38,gear_ids={id},offer_id=receipt.offer_id,save_account38=save_account,
                    native_transaction_id=receipt.native_transaction_id,rotation=receipt.rotation,intent=receipt.intent,
                    offer_fingerprint=receipt.offer_fingerprint,store=receipt.store,store_catalogue=receipt.store_catalogue,
                    native_valid_from_ms=receipt.native_valid_from_ms,native_valid_to_ms=receipt.native_valid_to_ms,policy_version=receipt.policy_version}
            end
        end
        end
    end
    return result,true,next(result) and "VALID_PLANS" or "EMPTY_VALID"
end
-- Legacy read-only callers use next(prospective_plans37(mod)). Preserve
-- their single-result success/foreign-account projection. Mutation guards
-- must use the explicit three-result NEXT41 status API above.
function Safety.prospective_plans37(mod)
    local plans,known,reason=Safety.prospective_plans41(mod)
    if known==true or reason=='ACCOUNT_ENTRY_ABSENT' then return plans end
    return plans,known
end
local MK_INTENTS36='_betterinventory_mk36_intents'
function Safety.mk_intent36(mod, id)
    if not mod or type(mod.get)~="function" then return nil,false end
    local ok,value=pcall(mod.get,mod,MK_INTENTS36)
    if not ok then return nil,false end
    if value==nil then return nil,true end
    if type(value)~='table' then return nil,false end
    local record=value[tostring(id)]
    if record==nil then return nil,true end
    if type(record)~='table' or type(record.owner)~='string' or type(record.source)~='string'
        or type(record.target)~='string' or type(record.target_master)~='string'
        or type(record.account)~='string' or type(record.pattern)~='string' or (record.status~='ACK' and record.status~='INTENT' and record.status~='REJECTED_AWAIT_READBACK' and record.status~='REJECTED_NATIVE' and record.status~='TARGET_CONFIRMED' and record.status~='SUPERSEDED_BY_VERIFIED_KEEPER') then return nil,false end
    if record.linked_acquisition77~=nil and (record.linked_acquisition77~=true or record.linked_intent72~=nil
        or record.linked_transaction72~=nil or record.linked_step72~=nil) then return nil,false end
    if record.linked_intent72~=nil or record.linked_transaction72~=nil or record.linked_step72~=nil then
        if not identity(record.linked_intent72) or not identity(record.linked_transaction72)
            or type(record.linked_step72)~='number' or record.linked_step72<1 or record.linked_step72>4
            or record.linked_step72~=math.floor(record.linked_step72) then return nil,false end
    end
    return record,true
end
function Safety.set_mk_intent36(mod,id,record,menu89,essential89)
    local previous,known=Safety.mk_intent36(mod,id)
    local _,journal_known,_,save_account=Safety.journal_status42(mod)
    if known~=true or journal_known~=true or (record and record.account~=save_account) then return false end
    local root=copy_map(setting(mod,MK_INTENTS36))
    root[tostring(id)]=record
    if essential89 then
        if not menu89 or not previous or previous.status~='INTENT' or type(record)~='table'
            or (record.status~='ACK' and record.status~='REJECTED_AWAIT_READBACK') then return false end
        local witness=copy_map(previous);witness.status=record.status
        if not table.equals(witness,record) or not menu89.begin_settlement89('MK_EXACT_LATE_ACK89') then return false end
    elseif menu89 and not menu89.begin_mutation88('MK_DURABLE_INTENT_OR_READBACK89') then return false end
    if not persist(mod,MK_INTENTS36,root) then return false end
    if menu89 or record and (record.linked_intent72 or record.linked_acquisition77==true) then
        return Safety.flush_setting72(mod,MK_INTENTS36,root)
    end
    return true
end
-- A terminal result settles ONLY its own purchase plan. It is not a
-- blanket authorization to retire a gear with a different active reservation.
local function terminal38(record)
    return record and (record.status=='REJECTED_NATIVE' or record.status=='TARGET_CONFIRMED' or record.status=='SUPERSEDED_BY_VERIFIED_KEEPER')
end
-- These fields are immutable BUY identity, distinct from the local switch
-- generation counter. A legacy terminal without an offer witness is not proof
-- for a new receipt. Missing optional values must agree on both sides.
local purchase_identity_fields={'offer_id','native_transaction_id','rotation','intent','offer_fingerprint',
    'store','store_catalogue','native_valid_from_ms','native_valid_to_ms','policy_version'}
function Safety.bind_plan42(record,plan)
    if plan and not plan.conflict then
        for _,field in ipairs(purchase_identity_fields) do record[field]=plan[field] end
        record.purchase_family42=plan.weapon_family
        record.purchase_old_keeper42=plan.replacement_target_gear_id
        record.purchase_reason42=plan.acquisition_reason
        record.purchase_strict42=plan.source_strict37==true
    end
    return record
end
function Safety.record_matches_plan42(record,plan)
    if type(record)~='table' or type(plan)~='table' or plan.conflict or not identity(plan.offer_id)
        or record.owner~=plan.character_id or record.account~=plan.save_account38
        or record.source~=plan.weapon_template or record.target~=plan.replacement_target_template
        or record.purchase_family42~=plan.weapon_family or record.purchase_old_keeper42~=plan.replacement_target_gear_id
        or record.purchase_reason42~=plan.acquisition_reason or record.purchase_strict42~=(plan.source_strict37==true) then return false end
    for _,field in ipairs(purchase_identity_fields) do if record[field]~=plan[field] then return false end end
    return identity(plan.intent) or identity(plan.native_transaction_id) or (identity(plan.offer_fingerprint) and plan.rotation~=nil)
end
function Safety.archive_terminal42(record)
    local out={status=record.status,owner=record.owner,account=record.account,source=record.source,target=record.target,
        target_master=record.target_master,generation38=record.generation38 or 1,
        purchase_family42=record.purchase_family42,purchase_old_keeper42=record.purchase_old_keeper42,
        purchase_reason42=record.purchase_reason42,purchase_strict42=record.purchase_strict42}
    for _,field in ipairs(purchase_identity_fields) do out[field]=record[field] end
    return out
end
function Safety.plan_settled38(record,plan)
    if not record or not plan or plan.conflict or record.owner~=plan.character_id or record.account~=plan.save_account38 then return false end
    local function matches(r)
        return terminal38(r) and Safety.record_matches_plan42(r,plan)
    end
    return matches(record) or matches(record.receipt_terminal38) or matches(record.previous_terminal38) or false
end
function Safety.mark_pending_reason36(mod,character_id,gear_id,item)
    local record,known=Safety.mk_intent36(mod,gear_id)
    if not known then return 'MK_SWITCH_JOURNAL_UNKNOWN' end
    if record then
        if record.owner~=tostring(character_id) then return 'MK_SWITCH_OWNER_CHANGED' end
        local save=Managers and Managers.save
        local ok,account=false,nil
        if save and type(save.save_data_account_id)=='function' then ok,account=pcall(save.save_data_account_id,save) end
        if not ok or account==nil or tostring(account)~=record.account then return 'MK_SWITCH_ACCOUNT_UNKNOWN_OR_CHANGED' end
        if not terminal38(record) then return 'MK_SWITCH_PENDING_READBACK' end
    end
    local plans,known_plans=Safety.prospective_plans41(mod,tostring(gear_id),item)
    if known_plans~=true then return "MK_RECEIPT_ACCOUNT_UNKNOWN" end
    local plan=plans[tostring(gear_id)]
    if plan and not Safety.plan_settled38(record,plan) then
        return plan.conflict and 'MK_PROSPECTIVE_RECEIPT_CONFLICT' or 'MK_PROSPECTIVE_TARGET_PENDING'
    end
end

function Safety.pending_gear(character_id)
    -- DMF injects get_mod into the script environment, including after reload;
    -- rawget(_G) can be nil while the pending-build provider is installed.
    local getter = get_mod
    if type(getter) ~= "function" then return nil, "PENDING_BUILD_RESOLVER_UNAVAILABLE" end
    local ok, advisor = pcall(getter, "PenanceAdvisor")
    if not ok then return nil, "PENDING_BUILD_PROVIDER_ERROR" end
    if not advisor then return {} end
    if type(advisor) ~= "table" or type(advisor.smart_penance_pending_gear28) ~= "function" then return nil, "PENDING_BUILD_PROVIDER_NOT_READY" end
    -- The owner reservation ledger is account-scoped; it must remain readable
    -- in operative selection without weakening the independent native preflight.
    local read, result = pcall(advisor.smart_penance_pending_gear28, character_id, "OWNER_RESERVATIONS30")
    if not read or type(result) ~= "table" or result.known ~= true or type(result.gear_ids) ~= "table" then
        return nil, "PENDING_BUILD_UNKNOWN"
    end
    return result.gear_ids
end

function Safety.auto_favorite(mod, character_id, gear_id)
    local current = setting(mod, AUTO_FAVORITES)
    return type(current) == "table" and current[tostring(gear_id)] == tostring(character_id)
end
function Safety.record_auto_favorites(mod, character_id, ids)
    local current = copy_map(setting(mod, AUTO_FAVORITES))
    for id in pairs(ids or {}) do current[tostring(id)] = tostring(character_id) end
    return persist(mod, AUTO_FAVORITES, current)
end
function Safety.clear_auto_favorite(mod, gear_id)
    local current = copy_map(setting(mod, AUTO_FAVORITES))
    if current[tostring(gear_id)] == nil then return true end
    current[tostring(gear_id)] = nil
    return persist(mod, AUTO_FAVORITES, current)
end

-- OFFLINE79: a single account-scoped keeper-crafting intent uses the existing
-- physical gear journal. Only exact acknowledged target readback can clear it.
function Safety.weapon107_pending79(mod)
    local _,known,_,save_account,account=Safety.journal_status42(mod)
    if known~=true then return nil,false end
    local ok,root=pcall(mod.get,mod,RECEIPTS)
    if not ok or root~=nil and type(root)~='table' then return nil,false end
    local found
    for id,r in pairs(root or {}) do
        if type(r)~='table' then return nil,false end
        if r.operation=='WEAPON107' then
            if type(r.account)~='string' or type(r.save_account)~='string' or r.gear_id~=id then return nil,false end
            if r.account==account then
                if found or r.save_account~=save_account then return nil,false end
                found=r
            end
        end
    end
    return found,true,save_account,account
end
function Safety.weapon107_transition79(mod,expected,replacement,undispatched)
    local prior,known,save_account,account=Safety.weapon107_pending79(mod)
    if not known or (prior~=nil)~=(expected~=nil) or prior and not table.equals(prior,expected) then return false end
    local r=replacement or expected
    if type(r)~='table' or r.account~=account or r.save_account~=save_account or not identity(r.gear_id)
        or r.operation~='WEAPON107' or not identity(r.character_id) then return false end
    local root=copy_map(setting(mod,RECEIPTS))
    if not expected and root[r.gear_id] then return false end
    if expected and replacement then
        local exact=copy_map(expected);exact.status='CRAFT_ACKNOWLEDGED79'
        if expected.status~='CRAFT_PENDING79' or not table.equals(exact,replacement) then return false end
    elseif replacement and replacement.status~='CRAFT_PENDING79' then return false
    elseif not replacement and expected.status~='CRAFT_ACKNOWLEDGED79'
        and not (undispatched==true and expected.status=='CRAFT_PENDING79') then return false end
    if expected then
        local ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),RECEIPTS)
        if not ok or type(disk)~='table' or type(disk[r.gear_id])~='table' or not table.equals(disk[r.gear_id],expected) then return false end
    end
    root[r.gear_id]=replacement
    if persist(mod,RECEIPTS,root) and Safety.flush_setting72(mod,RECEIPTS,root) then return true end
    -- If a removal cannot be verified on disk, keep the exact old fence.
    if expected then root[r.gear_id]=expected;persist(mod,RECEIPTS,root) end
    return false
end
function Safety.weapon107_hold79(mod,gear_id)
    local root=setting(mod,RECEIPTS)
    local r=type(root)=='table' and root[tostring(gear_id)]
    return type(r)=='table' and r.operation=='WEAPON107'
end

-- Read-only H40 ownership fence: an unresolved physical craft may not be
-- displaced by an inventory migration or another destructive owner.
function Safety.h40_pending_reason34(mod, character_id, gear_id)
    if Safety.weapon107_hold79(mod,gear_id) then return "WEAPON107_NATIVE_INTENT_PENDING79" end
    local root=setting(mod,"_hf117_h40_physical_weapon_ledger_v1")
    if root==nil then return nil end
    if type(root)~="table" then return "H40_LEDGER_UNKNOWN" end
    local save=Managers and Managers.save
    if not save or type(save.save_data_account_id)~="function" then return "H40_LEDGER_OWNER_UNKNOWN" end
    local ok,account=pcall(save.save_data_account_id,save)
    if not ok or account==nil then return "H40_LEDGER_OWNER_UNKNOWN" end
    local book=root[tostring(account)]
    if book==nil then return nil end
    if type(book)~="table" or book.version~=1 or type(book.items)~="table" then return "H40_LEDGER_UNKNOWN" end
    local rec=book.items[tostring(gear_id)]
    if rec==nil then return nil end
    if type(rec)~="table" or tostring(rec.character_id)~=tostring(character_id) then return "H40_GEAR_OWNER_UNKNOWN" end
    if rec.blocked then return "H40_RECORD_BLOCKED" end
    for _,kind in ipairs({"perks","traits"}) do
        local group=rec[kind]
        if group~=nil and type(group)~="table" then return "H40_LEDGER_UNKNOWN" end
        if group and (group.inflight~=nil or (group.blocked and group.block_reason~="manual_edit_detected")) then
            return "H40_NATIVE_INTENT_PENDING"
        end
    end
end

-- Read-only guard for the scoped ordinary disposal path. Old donor state
-- remains protected, including its whole family when attribution is uncertain.
function Safety.disposal_mastery_scope110(mod,id,keeper,pattern)
    local key='_hf117_h40_physical_weapon_ledger_v1'
    local root=setting(mod,key)
    if root==nil then return true end
    if type(root)~='table' or not Safety.setting_persisted89(mod,key,root)
        or type(pattern)~='string' or pattern=='' then return false end
    local saved=Safety.journal_scope84()
    local book=saved and root[saved]
    if not saved then return false end
    if not book then return true end
    if type(book)~='table' or book.version~=1
        or book.mastery_h40~=nil and type(book.mastery_h40)~='table'
        or book.mastery_wait146~=nil and type(book.mastery_wait146)~='table' then return false end
    local function collision(uuid)
        return uuid~=nil and (uuid==id or uuid==keeper)
    end
    local function category(family)
        if type(family)~='string' or family=='' then return nil end
        local ok,value=pcall(Mastery63.get_pattern_id_to_category_id,family)
        return ok and type(value)=='string' and value~='' and value or nil
    end
    local target=category(pattern)
    if not target then return false end
    for family,row in pairs(book.mastery_h40 or {}) do
        if type(row)~='table' then return false end
        local intent=row.fodder_intent
        if intent or row.fodder_blocked then
            local actual=category(family)
            if not actual or actual==target or family==pattern then return false end
            if intent then
                if type(intent)~='table' or intent.family and intent.family~=family
                    or intent.save_account and intent.save_account~=saved or collision(intent.id) then return false end
            end
        end
    end
    for family,row in pairs(book.mastery_wait146 or {}) do
        if type(row)~='table' then return false end
        local route,selected=row.selected_route62,row.selected_route64
        if row.pending_transaction or row.next_gear60 or route or selected then
            local actual=category(family)
            if not actual or actual==target or family==pattern or row.account_id~=saved
                or collision(row.next_gear60) then return false end
            if route then
                if type(route)~='table' or type(route.scope)~='table'
                    or route.scope.progression_pattern61~=family or route.scope.progression_save61~=saved
                    or collision(route.obsolete) or collision(route.scope.progression_old61)
                    or route.scope.progression_link72 and
                        (type(route.scope.progression_link72)~='table'
                            or collision(route.scope.progression_link72.keeper))
                    or Safety.linked_contains72(route.scope.progression_link72,id)
                    or keeper and Safety.linked_contains72(route.scope.progression_link72,keeper) then return false end
            end
            if selected and (type(selected)~='table' or selected.family~=family
                or selected.save_account~=saved or collision(selected.id)) then return false end
            if row.pending_transaction then return false end
        end
    end
    return true
end

function Safety.protected_reason(mod, character_id, gear_id, raw, allow_auto_favorite, migration32, menu_scope)
    local player_manager=Managers and Managers.player
    if menu_scope then
        local p=menu_scope.profile()
        if menu_scope.owner~=character_id or not menu_scope.valid() or type(p)~='table'
            or p.character_id~=character_id or type(p.loadout)~='table' then return 'MENU56_OWNER_UNVERIFIED' end
        for _,map in ipairs({p.loadout,p.loadout_item_ids or {}}) do
            for _,value in pairs(map) do
                local ref=type(value)=='table' and (value.gear_id or value.gearId or value.uuid) or value
                if tostring(ref)==tostring(gear_id) then return 'MENU56_ACTIVE_REFERENCE' end
            end
        end
    else
        local player=Native85.local_player85(player_manager)
        if not player or type(player.character_id)~="function" then return "CHARACTER_CONTEXT_UNKNOWN" end
        local read,id=pcall(player.character_id,player)
        if not read or tostring(id or "")~=tostring(character_id) then return "CHARACTER_CONTEXT_CHANGED" end
    end
    local links=Safety.progression_links61(mod)
    local role,link=Safety.progression_role71(links,character_id,gear_id)
    if not role then return 'PROGRESSION_RECEIPTS_UNKNOWN71' end
    if role~='UNBOUND' then
        if link.terminal94 then return 'PROGRESSION_TERMINAL_PARTICIPANT94' end
        local route=migration32 and migration32.progression61
        if role~='OBSOLETE' or not route or migration32.owner~=character_id
            or migration32.old~=link.old or migration32.new~=link.new
            or route.intent~=link.intent or route.pattern~=link.pattern
            or route.template~=link.template or route.wave~=link.wave
            or route.transaction79 and route.transaction79~=link.native_transaction_id
            or link.linked72 and (route.acquired72~=link.acquired or type(route.linked72)~="table" or not table.equals(route.linked72,link.linked72)) then
            return 'PROGRESSION_MIGRATION_OWNER_REQUIRED71'
        end
    end
    local item=raw
    if type(raw)=="table" and raw.masterDataInstance then
        local master=type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
        if type(master)~='string' or master=='' then return 'NATIVE_ITEM_IDENTITY_UNKNOWN37' end
        local read,exists=pcall(MasterItems.item_exists,master)
        if not read or exists~=true then return 'NATIVE_ITEM_IDENTITY_UNKNOWN37' end
        -- Native materialization validates overrides in place. Keep the
        -- fresh native gear snapshot intact for final proof and readback.
        local ok,materialized=pcall(MasterItems.get_item_instance,table.clone(raw),gear_id)
        if not ok or type(materialized)~='table' or rawget(materialized,'__gear_id')~=gear_id
            or rawget(materialized,'__temp_overrides')~=nil or materialized.name~=master then return "NATIVE_ITEM_IDENTITY_UNKNOWN37" end
        item=materialized
    end
    local identity_hold=Safety.protected_item37(item)
    if identity_hold then return identity_hold end
    local mk=Safety.mark_pending_reason36(mod,character_id,gear_id,item)
    if mk then return mk end
    local h40=Safety.h40_pending_reason34(mod,character_id,gear_id)
    if h40 then return h40 end
    local intents=setting(mod,"_betterinventory_migration32")
    if type(intents)=="table" then
        for _, plan in pairs(intents) do
            if type(plan)=="table" and plan.owner==character_id then
                if plan.new==gear_id or (plan.old==gear_id and
                    (not migration32 or migration32.old~=plan.old or migration32.new~=plan.new or migration32.owner~=plan.owner)) then
                    return "MIGRATION_REQUIRED_OR_PENDING"
                end
            end
        end
    end
    local pending, reason = Safety.pending_gear(character_id)
    if not pending then return reason end
    if pending[tostring(gear_id)] then return "PENDING_SMARTPOKUTY_BUILD" end
    if raw and (raw.locked == true or raw.is_locked == true) then return "ITEM_LOCKED" end
    local save = Managers and Managers.save
    if not save or type(save.character_data) ~= "function" then return "FAVORITE_STATE_UNKNOWN" end
    local ok, data = pcall(save.character_data, save, character_id)
    if not ok or type(data) ~= "table" or type(data.favorite_items) ~= "table" then return "FAVORITE_STATE_UNKNOWN" end
    if data.profile_presets~=nil and type(data.profile_presets)~="table" then return "PRESET_STATE_UNKNOWN" end
    for key,preset in pairs(data.profile_presets or {}) do
        -- Native ProfileUtils stores a scalar schema version alongside presets.
        -- It is not a preset and cannot contain a gear reference. Other unknown
        -- scalar entries remain fail closed.
        if type(preset)~="table" then
            if key~='profile_presets_version' or type(preset)~='number' then return "PRESET_STATE_UNKNOWN" end
        else
        for _,field in ipairs({"penance_advisor_manual_weapons","penance_advisor_auto_weapons",
                "penance_advisor_manual_curios","penance_advisor_auto_curios"}) do
            local map=preset[field]
            if map~=nil and type(map)~="table" then return "PRESET_PIN_STATE_UNKNOWN" end
            for _,value in pairs(map or {}) do
                local ref=type(value)=="table" and (value.gear_id or value.gearId or value.uuid) or value
                if tostring(ref)==tostring(gear_id) then return "PRESET_PIN_MIGRATION_REQUIRED" end
            end
        end
        end
    end
    -- All destructive lanes must see the same known saved references.
    local function contains(value,depth,seen)
        if tostring(value)==tostring(gear_id) then return true end
        if type(value)~="table" or seen[value] then return false end
        if depth>24 then return true end
        seen[value]=true
        for key,v in pairs(value) do
            if tostring(key)==tostring(gear_id) or contains(v,depth+1,seen) then return true end
        end
        return false
    end
    for _,field in ipairs({"profile_presets","loadout_vault","loadout","loadout_item_ids"}) do
        if contains(data[field],0,{}) then return "SAVED_REFERENCE_MIGRATION_REQUIRED" end
    end
    local customization=setting(mod,"custom_item_name_and_colors")
    if customization~=nil and (type(customization)~="table" or contains(customization,0,{})) then
        return "CUSTOMIZATION_MIGRATION_REQUIRED"
    end
    if data.favorite_items[tostring(gear_id)] == true then
        if not allow_auto_favorite or not Safety.auto_favorite(mod, character_id, gear_id) then
            return "MANUAL_OR_LEGACY_FAVORITE_NO_AUTOMATION_PROVENANCE"
        end
    end
end

local function read_gear(service,admission111)
    if not service or type(service.fetch_gear) ~= "function" or type(service.invalidate_gear_cache) ~= "function" then
        return reject("NATIVE_GEAR_READBACK_UNAVAILABLE")
    end
    if admission111 and service._backend_gear_promise then return reject('NATIVE_GEAR_READ_ALREADY_PENDING111') end
    local ok, err = pcall(service.invalidate_gear_cache, service)
    if not ok then return reject("NATIVE_GEAR_INVALIDATION_FAILED:" .. tostring(err)) end
    local read, promise = pcall(service.fetch_gear, service)
    if not read or not promise or type(promise.next) ~= "function" or type(promise.catch) ~= "function" then
        return reject("NATIVE_GEAR_READBACK_UNAVAILABLE")
    end
    return promise
end
-- Menu retirement gets an authoritative owner profile AFTER the fresh gear
-- read, then performs all existing synchronous preflight checks. No global
-- exception to the local-player guard is introduced.
local function read_for_owner(service,owner,scope)
    if scope and (scope.owner~=owner or not scope.valid()) then return reject("MENU56_CONTEXT_CHANGED88") end
    local read=read_gear(service,true)
    if not scope then return read end
    return scope.read88(read,"retirement_gear"):next(function(raw)
        if scope.owner~=owner or not scope.valid() then return reject('MENU56_CONTEXT_CHANGED') end
        return scope.refresh_profile():next(function(profile)
            if not scope.valid() or profile.character_id~=owner then return reject('MENU56_OWNER_UNVERIFIED') end
            return raw
        end)
    end)
end
local function dispatch_owned(scope,fn,mod)
    if scope then return scope.dispatch(fn) end
    return mod.dispatch_disposal109(fn)
end
local function index_gear(source)
    if type(source) ~= "table" then return nil end
    local out = {}
    for key, raw in pairs(source) do
        if type(raw) ~= "table" then return nil end
        local id = raw.uuid or raw.gear_id or raw.gearId or key
        if type(id) ~= "string" or id == "" or out[id]
            or raw.uuid~=nil and raw.uuid~=id or raw.gear_id~=nil and raw.gear_id~=id
            or raw.gearId~=nil and raw.gearId~=id or type(key)=='string' and key~=id then return nil end
        out[id] = raw
    end
    return out
end

-- Native GearService returns an array of operations; the native inventory UI
-- reads operation.rewards[j].type and .amount. Never infer a sale price from
-- an item tooltip, wallet movement, or absence alone. Compact and bounded.
function Safety.native_sale_rewards58(operation)
    local rows=type(operation)=='table' and operation.rewards
    if type(rows)~='table' or #rows>32 then return nil end
    local n=0;local rewards={}
    for k,row in pairs(rows) do
        n=n+1
        if type(k)~='number' or k<1 or k>#rows or k~=math.floor(k) or type(row)~='table'
            or type(row.type)~='string' or #row.type>64 or not row.type:match('^[%w_%-]+$')
            or type(row.amount)~='number' or row.amount~=row.amount or row.amount<0
            or row.amount>=math.huge or row.amount~=math.floor(row.amount) then return nil end
        local total=(rewards[row.type] or 0)+row.amount
        if total>=math.huge or total>9007199254740991 then return nil end
        rewards[row.type]=total
    end
    if n~=#rows then return nil end
    return rewards
end
local function sale_ack58(result,id)
    local found
    for _,op in ipairs(type(result)=='table' and result or {}) do
        if type(op)=='table' and tostring(op.gearId or op.gear_id or '')==id then
            if found or (op.op~=nil and op.op~='delete') or op.error or op.success==false then return nil end
            found=op
        end
    end
    return found
end
local function audit_field58(value)
    return (type(value)=='string' or type(value)=='number') and tostring(value):gsub('[%c%s=]','_'):sub(1,160) or 'UNKNOWN'
end
local function sale_master58(raw)
    return type(raw)=='table' and type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
        or type(raw)=='table' and (raw.master_item_id or raw.masterItemId) or nil
end
local function sale_log58(mod,owner,id,receipt,state)
    if not mod or type(mod.info)~='function' then return end
    local rewards=type(receipt)=='table' and receipt.rewards58
    local values={}
    if type(rewards)=='table' then
        for k,v in pairs(rewards) do values[#values+1]=audit_field58(k)..':'..audit_field58(v) end
        table.sort(values)
    end
    local detail=type(rewards)=='table' and (#values>0 and table.concat(values,',') or 'NONE') or 'UNKNOWN'
    pcall(mod.info,mod,'%s',string.format('TRANSACTION58 action=SELL state=%s owner=%s gear=%s master=%s rewards=%s credits=%s reward_source=%s request_id=%s',
        state,audit_field58(owner),audit_field58(id),audit_field58(receipt and receipt.master58),detail,
        audit_field58(type(rewards)=='table' and (rewards.credits or 0) or nil),
        type(rewards)=='table' and 'NATIVE_OPERATION_REWARDS' or 'NOT_EXPOSED',audit_field58(receipt and receipt.request_id)))
end

-- A strict lifecycle sale needs its correlated native ACK even when the
-- item has already disappeared. Use the fresh owner snapshot on restart.
-- Existing sale receipts, exact affected rows only. A durable transition
-- must not overwrite a newer row or restore an older whole-root snapshot.
function Safety.cleanup_sale_root97(mod)
    local ok,local_root=pcall(mod.get,mod,RECEIPTS)
    local read,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),RECEIPTS)
    if not ok or not read or local_root~=nil and type(local_root)~='table'
        or disk~=nil and type(disk)~='table' then return nil end
    local_root=local_root or {};disk=disk or {}
    if not table.equals(local_root,disk) then return nil end
    return table.clone(local_root)
end
function Safety.commit_cleanup_rows97(mod,prior,desired)
    local root=Safety.cleanup_sale_root97(mod)
    if not root then return false end
    local function equal(a,b)
        return a==b or type(a)=='table' and type(b)=='table' and table.equals(a,b)
    end
    local affected={}
    for id,row in pairs(prior) do if not equal(row,desired[id]) then affected[id]=true end end
    for id,row in pairs(desired) do if not equal(row,prior[id]) then affected[id]=true end end
    for id in pairs(affected) do if not equal(root[id],prior[id]) then return false end end
    for id in pairs(affected) do root[id]=desired[id] and table.clone(desired[id]) or nil end
    if not next(affected) then return true end
    return persist(mod,RECEIPTS,root) and Safety.flush_setting72(mod,RECEIPTS,root)
end
-- A correlated native sale ACK proves the reward; a subsequent native wallet
-- snapshot proves current available funds, not that an observed balance delta
-- was uniquely caused by the sale. Never assume equality under concurrent activity.
local function read_sale_wallet117(mod,owner,receipt,current,menu_scope)
    local saved,account,backend,save,auth=Safety.journal_scope84()
    local env=rawget(_G,'BACKEND_ENV')
    local store=Managers and Managers.data_service and Managers.data_service.store
    local api=backend and backend.interfaces and backend.interfaces.wallet
    local rewards=receipt and receipt.rewards58
    local function valid()
        local a,b,c,d,e=Safety.journal_scope84()
        return current() and saved and account and a==saved and b==account and c==backend and d==save and e==auth
            and rawget(_G,'BACKEND_ENV')==env and Managers.data_service.store==store
            and backend.interfaces.wallet==api and receipt.saved108==saved and receipt.account108==account
            and receipt.environment108==tostring(env) and receipt.character_id==owner
            and receipt.status=='SELL_ACKNOWLEDGED' and receipt.wallet_required117==true
    end
    if not valid() or type(rewards)~='table' or not next(rewards) or not store or not api
        or type(store.invalidate_wallets_cache)~='function' or type(store.account_wallets)~='function'
        or type(api.character_wallets)~='function' then return reject('SELL_WALLET_CONTEXT_OR_REWARD_UNKNOWN117') end
    local function amount(v)
        return type(v)=='number' and v==v and v>=0 and v<=9007199254740991 and v%1==0
    end
    for k,v in pairs(rewards) do
        if type(k)~='string' or not amount(v) then return reject('SELL_WALLET_REWARD_UNKNOWN117') end
    end
    local function read(fn,obj,...)
        local ok,p=pcall(fn,obj,...)
        if not ok or not p or type(p.next)~='function' then return reject('SELL_WALLET_PORT_FAILED117') end
        if menu_scope then p=menu_scope.read88(p,'sale_wallet_readback117',true) end
        return p
    end
    local ok=pcall(store.invalidate_wallets_cache,store)
    if not ok or not valid() then return reject('SELL_WALLET_REFRESH_FAILED117') end
    return read(store.account_wallets,store,true):next(function(account_rows)
        if not valid() then return reject('SELL_WALLET_CONTEXT_CHANGED117') end
        return read(api.character_wallets,api,owner):next(function(character_rows)
            if not valid() then return reject('SELL_WALLET_CONTEXT_CHANGED117') end
            local balances={}
            local function collect(rows,scope,expected_owner)
                if type(rows)~='table' then return false end
                local count=0
                for k,row in pairs(rows) do
                    count=count+1
                    if type(k)~='number' or k%1~=0 or k<1 or k>#rows or type(row)~='table'
                        or type(row.balance)~='table' or type(row.balance.type)~='string' then return false end
                    local currency=row.balance.type
                    if rewards[currency]~=nil then
                        if balances[currency] or not amount(row.balance.amount)
                            or row.owner~=nil and row.owner~=expected_owner
                            or row.lastTransactionId~=nil and not amount(row.lastTransactionId) then return false end
                        balances[currency]={scope=scope,owner=expected_owner,amount=row.balance.amount,sequence=row.lastTransactionId}
                    end
                end
                return count==#rows
            end
            if not collect(account_rows,'account',account) or not collect(character_rows,'character',owner) then
                return reject('SELL_WALLET_SCOPE_OR_BALANCE_UNKNOWN117')
            end
            for currency,reward in pairs(rewards) do
                if not balances[currency] then return reject('SELL_REWARD_WALLET_MISSING117') end
            end
            for currency,reward in pairs(rewards) do
                local b=balances[currency]
                if type(mod.info)=='function' then pcall(mod.info,mod,'SALE_WALLET117 currency=%s scope=%s reward=%s balance=%s sequence=%s',
                    currency,b.scope,tostring(reward),tostring(b.amount),tostring(b.sequence or 'NOT_EXPOSED')) end
            end
            return balances
        end)
    end)
end

-- Do not infer the save/account from a currently absent UUID. An old
-- unpriced ACK has no wallet witness and needs its own request reference.
local function scoped_ack119(root,id,r,saved,account)
    if not saved or not account or not r or r.saved108~=saved or r.account108~=account
        or r.environment108~=tostring(rawget(_G,'BACKEND_ENV')) or type(r.master58)~='string' or r.master58==''
        or r.wallet_required117~=nil and r.wallet_required117~=true then return false end
    if r.request_id==nil then return r.wallet_required117==true end
    if type(r.request_id)~='string' or r.request_id=='' then return false end
    for key,other in pairs(root) do
        if key~=id and (type(other)~='table' or other.request_id==r.request_id) then return false end
    end
    return true
end
local function reconcile_sell97(mod, character_id, id, source, expected117, wallet117)
    local _,known,_,saved,account=Safety.journal_status42(mod)
    if known~=true then return false,"MK_RECEIPT_ACCOUNT_UNKNOWN" end
    local receipts=Safety.cleanup_sale_root97(mod)
    if not receipts then return false,'SELL_JOURNAL_READBACK_UNKNOWN97' end
    local receipt = receipts[id]
    if type(receipt) ~= "table" or receipt.character_id ~= character_id
        or receipt.operation ~= "SELL" then return nil end
    if not scoped_ack119(receipts,id,receipt,saved,account) then
        return false,'SALE_SCOPE_CHANGED108'
    end
    if receipt.status ~= "SELL_ACKNOWLEDGED" or receipt.reason == "UNRELATED_GEAR_MISSING" then
        return false, "SELL_NATIVE_ACK_UNCONFIRMED_NO_RESEND"
    end
    if expected117 and not Safety.same105(receipt,expected117) then return false,'SELL_RECEIPT_CHANGED117' end
    if receipt.wallet_required117==true and type(wallet117)~='table' then return false,'SELL_WALLET_READBACK_REQUIRED117' end
    local gear = index_gear(source)
    if not gear or gear[id] then return false, "SELL_GEAR_ABSENCE_UNCONFIRMED_NO_RESEND" end
    local desired=table.clone(receipts);desired[id]=nil
    if not Safety.commit_cleanup_rows97(mod,receipts,desired) then return false, "SELL_SETTLEMENT_PERSIST_FAILED" end
    sale_log58(mod,character_id,id,receipt,receipt.wallet_required117 and 'ACK_ABSENCE_WALLET_RECOVERED117' or 'ACK_AND_ABSENCE_RECOVERED')
    return true, receipt.request_id
end
function Safety.reconcile_migration_sell(mod,character_id,id,source,expected119)
    return reconcile_sell97(mod,character_id,id,source,expected119)
end
local function recover_sale117(mod,owner,id,row,source,current,menu_scope,before_commit)
    local function finish(wallet)
        if not current() then return false end
        local root=Safety.cleanup_sale_root97(mod)
        if not root or not Safety.same105(root[id],row) or not before_commit() then return false end
        return reconcile_sell97(mod,owner,id,source,row,wallet)==true
    end
    if row.wallet_required117==true then
        return read_sale_wallet117(mod,owner,row,current,menu_scope):next(finish):catch(function()return false end)
    end
    return Promise.resolved(finish(nil))
end

-- A direct sale has already been acknowledged. Only settle its local
-- receipt on an exact current full native read, never issue a delete.
function Safety.direct_ack108(mod,owner,observed)
    local root=Safety.cleanup_sale_root97(mod)
    local chosen
    for id,row in pairs(root or {}) do
        if type(row)=='table' and row.operation=='SELL' and row.status=='SELL_ACKNOWLEDGED'
            and scoped_ack119(root,id,row,observed.save,observed.account)
            and row.direct97==true and row.character_id==owner and row.saved108==observed.save
            and row.account108==observed.account and row.environment108==tostring(observed.env)
            and type(id)=='string' and id~='' and type(row.master58)=='string' and row.master58~=''
            and row.reason~='UNRELATED_GEAR_MISSING' and (not chosen or id<chosen.id) then
            chosen={id=id,key='sale:'..id,row=table.clone_instance(row),owner=owner}
        end
    end
    return chosen
end
function Safety.finish_direct108(mod,sale,source,current)
    local index=index_gear(source)
    local function separate()
        if not current() or not index or not next(index) or index[sale.id] then return false end
        local migrations=setting(mod,'_betterinventory_migration32')
        if migrations and type(migrations)~='table' then return false end
        for id,p in pairs(migrations or {}) do
            if type(p)~='table' or id==sale.id or p.old==sale.id or p.new==sale.id then return false end
        end
        local receipts=Safety.cleanup_sale_root97(mod)
        return receipts and Safety.same105(receipts[sale.id],sale.row)==true
    end
    if not separate() then return Promise.resolved(false) end
    return recover_sale117(mod,sale.owner,sale.id,sale.row,source,separate,nil,separate)
end

-- Direct weapon sales share the same cleanup journal. Recover at most one
-- acknowledged exact row per already-qualified native owner snapshot. The
-- existing migration owner retains its own terminal participant protocol.
function Safety.reconcile_direct_sale97(mod,owner,source,menu_scope,before_write100,current)
    local receipts=Safety.cleanup_sale_root97(mod)
    if not receipts then return Promise.resolved(false) end
    local migrations=setting(mod,'_betterinventory_migration32')
    if migrations~=nil and type(migrations)~='table' then return Promise.resolved(false) end
    local index=index_gear(source)
    if not index then return Promise.resolved(false) end
    local selected
    local saved,account=Safety.journal_scope84()
    for id,row in pairs(receipts) do
        if type(id)=='string' and not index[id] and type(row)=='table' and scoped_ack119(receipts,id,row,saved,account) and row.direct97==true and row.operation=='SELL'
            and row.character_id==owner and row.status=='SELL_ACKNOWLEDGED' and not (migrations and migrations[id])
            and row.reason~='UNRELATED_GEAR_MISSING' and (not selected or id<selected) then selected=id end
    end
    if not selected then return Promise.resolved(false) end
    local function commit()
        local latest=setting(mod,'_betterinventory_migration32')
        if not current() or latest~=nil and (type(latest)~='table' or latest[selected]) then return false end
        if menu_scope and (not menu_scope.valid() or not menu_scope.begin_mutation88('DIRECT_SALE_TERMINAL97')) then return false end
        if before_write100 and before_write100('DIRECT_SALE_TERMINAL97')~=true then return false end
        return true
    end
    return recover_sale117(mod,owner,selected,receipts[selected],source,current,menu_scope,commit)
end

-- Existing callers retain their native account-mutation lease through both
-- reads. A resolved delete_gear_batch is not a proof: native GearService catches
-- individual batch failures and can resolve an empty operations list.
function Safety.delete_verified(mod, service, character_id, ids, owner_revalidate, migration32, menu_scope,strict_sale97,retained114)
    if type(character_id) ~= "string" or character_id == "" or type(ids) ~= "table" or #ids < 1 or #ids > Safety.max_batch then
        return reject("INVALID_DELETE_CONTEXT_OR_BATCH")
    end
    local require_ack97=migration32~=nil or strict_sale97==true
    if require_ack97 and #ids~=1 then return reject('STRICT_SALE_SINGLE_ITEM_REQUIRED97') end
    local requested = {}
    for _, id in ipairs(ids) do
        if type(id) ~= "string" or id == "" or requested[id] then return reject("INVALID_DELETE_ID") end
        requested[id] = true
    end
    local _,known=Safety.journal_status42(mod)
    local saved97,account97,backend97,save97,auth97=Safety.journal_scope84()
    local env97=rawget(_G,'BACKEND_ENV')
    local function current97()
        local a,b,c,d,e=Safety.journal_scope84()
        return saved97 and account97 and a==saved97 and b==account97 and c==backend97 and d==save97 and e==auth97
            and rawget(_G,'BACKEND_ENV')==env97 and Managers and Managers.data_service and Managers.data_service.gear==service
            and (not menu_scope or menu_scope.account_current88())
    end
    if known~=true or not current97() then return reject("MK_RECEIPT_ACCOUNT_UNKNOWN") end
    return read_for_owner(service,character_id,menu_scope):next(function(source)
        local _,current=Safety.journal_status42(mod)
        if current~=true or not current97() then return reject("MK_RECEIPT_ACCOUNT_UNKNOWN") end
        local before = index_gear(source)
        if not before then return reject("NATIVE_GEAR_SNAPSHOT_UNREADABLE") end
        local expected97=Safety.cleanup_sale_root97(mod)
        if not expected97 then return reject('DELETE_JOURNAL_READBACK_UNKNOWN97') end
        local receipts=table.clone(expected97)
        local function persist_delete88(removal)
            if not current97() then return false end
            if not Safety.commit_cleanup_rows97(mod,expected97,receipts) then return false end
            expected97=table.clone(receipts)
            return true
        end
        local migrations = setting(mod, "_betterinventory_migration32")
        -- Settle absent historical receipts using this authoritative GET only.
        -- A receipt recording collateral loss is deliberately retained.
        for id,receipt in pairs(receipts) do
            if type(receipt)=="table" and receipt.character_id==character_id and not before[id]
                and receipt.operation~="MASTERY" and receipt.operation~="SELL" and receipt.operation~="WEAPON107"
                and receipt.reason~="UNRELATED_GEAR_MISSING" and not requested[id]
                and not (type(migrations)=="table" and migrations[id]) then receipts[id]=nil end
        end
        local count = 0
        for _ in pairs(receipts) do count = count + 1 end
        local already_absent = true
        for _, id in ipairs(ids) do
            local prior, raw = receipts[id], before[id]
            if prior then
                if type(prior)~="table" or prior.character_id~=character_id then return reject("DELETE_RECEIPT_CONTEXT_UNKNOWN") end
                if prior.operation=="MASTERY" then return reject("MASTERY_RECEIPT_REQUIRES_XP_READBACK") end
                if prior.operation=="WEAPON107" then return reject("WEAPON107_RECEIPT_REQUIRES_READBACK79") end
                if prior.operation=="SELL" or migration32 then return reject("SELL_PENDING_READBACK_NO_RESEND") end
                -- Unknown native results are reconciled by a GET only. Never
                -- resend a destructive request simply because the item remains.
                if raw or prior.reason == "UNRELATED_GEAR_MISSING" then return reject("DELETE_PENDING_READBACK_NO_RESEND") end
            elseif not raw then
                return reject("DELETE_TARGET_MISSING_BEFORE_DISPATCH")
            end
            if raw then
                already_absent = false
                local owner = raw.characterId
                if owner ~= character_id or raw.characterId~=nil and raw.character_id~=nil
                    and raw.characterId~=raw.character_id then return reject("DELETE_OWNER_CHANGED") end
                local reason = Safety.protected_reason(mod, character_id, id, raw, false, migration32, menu_scope)
                if reason then return reject(reason) end
            end
        end
        if already_absent then
            for _, id in ipairs(ids) do receipts[id] = nil end
            if not persist_delete88(true) then return reject("DELETE_RECEIPT_PERSIST_FAILED") end
            return { next28_readback = "ABSENCE_CONFIRMED", recovered = true }
        end
        if type(mod.refresh_disposal111)~='function' then return reject('DISPOSAL_REFERENCE_PORT_UNKNOWN111') end
        return mod.refresh_disposal111(character_id,before,menu_scope,migration32):next(function(ok)
        if not ok or not current97() then return reject('DISPOSAL_NATIVE_REFERENCE_CHANGED111') end
        local conflict109=mod.disposal_block109('SELL',character_id,ids,before,migration32,retained114==true and type(owner_revalidate)=='function')
        if conflict109 then return reject(conflict109) end
        if count + #ids > 128 then return reject("DELETE_RECEIPT_CAPACITY_REQUIRES_RECONCILIATION") end
        for _, id in ipairs(ids) do
            receipts[id] = { character_id = character_id, status = "DELETE_PENDING",
                operation = require_ack97 and "SELL" or nil,
                direct97=strict_sale97==true and not migration32 or nil,
                wallet_required117=strict_sale97==true and not migration32 or nil,
                saved108=saved97,account108=account97,environment108=tostring(env97) }
        end
        if menu_scope and not menu_scope.begin_mutation88('DELETE_DURABLE_INTENT') then return reject('DELETE_INTENT_CONTEXT_CHANGED88') end
        if not persist_delete88() then return reject("DELETE_INTENT_PERSIST_FAILED") end
        -- The fresh GET yielded. Existing owners must recheck live equipment,
        -- saved presets and their lease now, before the no-yield native dispatch.
        if owner_revalidate ~= nil then
            local checked, allowed, reason = pcall(owner_revalidate, ids, before)
            if not checked or allowed ~= true then
                for _, clear_id in ipairs(ids) do receipts[clear_id] = nil end
                persist_delete88(true)
                return reject(reason or "DELETE_OWNER_REVALIDATION_FAILED")
            end
        end
        -- Recheck the pending build immediately before native dispatch; this
        -- callback contains no yield between validation and the existing API.
        for _, id in ipairs(ids) do
            local reason = Safety.protected_reason(mod, character_id, id, before[id], false, migration32, menu_scope)
            if reason then
                for _, clear_id in ipairs(ids) do receipts[clear_id] = nil end
                persist_delete88(true)
                return reject(reason)
            end
        end
        if migration32 and type(mod.info)=="function" then
            mod:info("ROUTE32 route=SELL state=NATIVE_DISPATCH gear=%s",ids[1])
        end
        conflict109=mod.disposal_block109('SELL',character_id,ids,before,migration32,retained114==true and type(owner_revalidate)=='function')
        if conflict109 or not current97() then
            for _,clear_id in ipairs(ids) do receipts[clear_id]=nil end
            persist_delete88(true)
            return reject(conflict109 or 'DELETE_CONTEXT_CHANGED109')
        end
        local ok, native = pcall(dispatch_owned,menu_scope,function()return service:delete_gear_batch(ids)end,mod)
        if not ok or not native or type(native.next) ~= "function" or type(native.catch) ~= "function" then
            return reject("DELETE_NATIVE_RESULT_UNKNOWN")
        end
        return native:next(function(result)
            if not current97() then return reject("DELETE_ACK_CONTEXT_CHANGED88") end
            if require_ack97 then
                local acknowledgement=sale_ack58(result,ids[1])
                if not acknowledgement then return reject("SELL_NATIVE_ACK_UNCONFIRMED_NO_RESEND") end
                local receipt=receipts[ids[1]]
                receipt.status="SELL_ACKNOWLEDGED"
                receipt.rewards58=Safety.native_sale_rewards58(acknowledgement)
                local master=sale_master58(before[ids[1]])
                if type(master)=="string" then receipt.master58=master:sub(1,240) end
                local request_id=acknowledgement.requestId or acknowledgement.request_id
                if type(request_id)=="string" and request_id~="" then receipt.request_id=request_id end
                if not persist_delete88() then return reject("SELL_ACK_PERSIST_FAILED") end
                if type(mod.info)=="function" then
                    mod:info("ROUTE33 route=SELL state=NATIVE_ACK gear=%s request_id=%s",ids[1],
                        receipt.request_id or "NOT_EXPOSED")
                end
            end
            local read=read_gear(service)
            if menu_scope then read=menu_scope.read88(read,"delete_readback",true) end
            return read:next(function(fresh_source)
                if not current97() then return reject("DELETE_READBACK_CONTEXT_CHANGED88") end
                local after = index_gear(fresh_source)
                if not after then return reject("DELETE_READBACK_UNREADABLE") end
                for id in pairs(before) do
                    if not requested[id] and not after[id] then
                        for _, target in ipairs(ids) do receipts[target].reason = "UNRELATED_GEAR_MISSING" end
                        persist_delete88()
                        return reject("UNRELATED_GEAR_MISSING")
                    end
                end
                for _, id in ipairs(ids) do
                    if after[id] then return reject("DELETE_ACK_WITHOUT_ABSENCE") end
                end
                local function settle117()
                if not current97() then return reject('DELETE_SETTLEMENT_CONTEXT_CHANGED117') end
                local settled58={}
                for _,id in ipairs(ids) do
                    local ack=sale_ack58(result,id)
                    if ack then
                        local row=receipts[id] or {}
                        row.rewards58=Safety.native_sale_rewards58(ack)
                        row.master58=row.master58 or sale_master58(before[id])
                        settled58[id]=row
                    end
                    receipts[id]=nil
                end
                if not persist_delete88(true) then return reject("DELETE_SETTLEMENT_PERSIST_FAILED") end
                for _,id in ipairs(ids) do
                    if settled58[id] then sale_log58(mod,character_id,id,settled58[id],settled58[id].wallet_required117 and 'ACK_ABSENCE_WALLET_CONFIRMED117' or 'ACK_AND_ABSENCE_CONFIRMED')
                    else sale_log58(mod,character_id,id,nil,'ABSENCE_ONLY_ACK_UNKNOWN') end
                end
                return result
                end
                local row=receipts[ids[1]]
                if row and row.wallet_required117 then
                    return read_sale_wallet117(mod,character_id,row,current97,menu_scope):next(settle117)
                end
                return settle117()
            end)
        end)
        end)
    end)
end

-- NEXT29: a receipt in the SAME cleanup journal binds a source-verified owned
-- surplus item to native extraction. The caller retains the existing account
-- mutation lease; this helper has no scheduler, inventory policy or retry POST.
-- Native CraftingService can resolve after a refused batch, so its Promise alone
-- never confirms sacrifice. Require ACK IDs/XP, a fresh absence GET and XP GET.
-- Strict account inventory read for extraction evidence. The UI GearService
-- cache is not an authoritative absence witness after a native mutation.
local function mastery_gear64(owner,scope,essential88)
    local saved,account,backend,save,auth=Native85.account_scope85()
    local native=backend and backend.interfaces and backend.interfaces.gear
    local gear=Managers and Managers.data_service and Managers.data_service.gear
    local live85=not scope and Native85.local_player85()
    local env85=rawget(_G,"BACKEND_ENV")
    local function valid()
        local d,a,b,s,g=Native85.account_scope85()
        if not account or a~=account or d~=saved or b~=backend or s~=save or g~=auth
            or rawget(_G,"BACKEND_ENV")~=env85 or not backend.interfaces or backend.interfaces.gear~=native
            or not Managers.data_service or Managers.data_service.gear~=gear then return false end
        if scope then return scope.owner==owner and (essential88==true and scope.account_current88() or essential88~=true and scope.valid()) end
        local player=Native85.local_player85()
        return player and player==live85 and type(player.character_id)=='function' and tostring(player:character_id())==owner
    end
    if not valid() or not native or type(native.fetch)~='function' then return reject('MASTERY_AUTHORITATIVE_GEAR_CONTEXT_UNKNOWN64') end
    local read=native:fetch()
    if scope then read=scope.read88(read,'extraction_gear',essential88==true) end
    return read:next(function(raw)
        if not valid() or type(raw)~='table' then return reject('MASTERY_AUTHORITATIVE_GEAR_CONTEXT_CHANGED64') end
        if scope and essential88~=true then
            return scope.refresh_profile():next(function(p)
                if not valid() or type(p)~='table' or tostring(p.character_id)~=owner then return reject('MASTERY_OWNER_READBACK_UNKNOWN64') end
                return raw
            end)
        end
        return raw
    end)
end
function Safety.extract_verified(mod, gear, crafting, mastery, character_id, candidate, mastery_before, owner_revalidate, migration32, menu_scope, claim63, read63)
    local id=type(candidate)=="table" and candidate.gear_id
    local pattern=type(candidate)=="table" and candidate.parent_pattern
    local baseline=tonumber(type(mastery_before)=="table" and mastery_before.current_xp)
    if type(id)~="string" or id=="" or type(pattern)~="string" or pattern==""
        or type(character_id)~="string" or character_id=="" or not baseline
        or baseline~=baseline or baseline<0 or baseline==math.huge
        or type(owner_revalidate)~="function" or not crafting
        or type(crafting.extract_weapon_mastery)~="function" or not mastery
        or type(read63)~='function' then
        return reject("MASTERY_CONTEXT_UNVERIFIED")
    end
    local _,known=Safety.journal_status42(mod)
    if known~=true then return reject("MK_RECEIPT_ACCOUNT_UNKNOWN") end
    local save109,account109,backend109,manager109,auth109=Safety.journal_scope84()
    local env109=rawget(_G,'BACKEND_ENV')
    local function current109()
        local a,b,c,d,e=Safety.journal_scope84()
        local ds=Managers and Managers.data_service
        return save109 and account109 and save109==a and account109==b and backend109==c and manager109==d
            and auth109==e and rawget(_G,'BACKEND_ENV')==env109 and ds and ds.gear==gear
            and ds.crafting==crafting and ds.mastery==mastery
    end
    return mastery_gear64(character_id,menu_scope):next(function(source)
        local _,current=Safety.journal_status42(mod)
        if current~=true then return reject("MK_RECEIPT_ACCOUNT_UNKNOWN") end
        local before=index_gear(source)
        if not before then return reject("MASTERY_GEAR_SNAPSHOT_UNREADABLE") end
        local expected109=Safety.cleanup_sale_root97(mod)
        if not expected109 then return reject('MASTERY_RECEIPT_PREIMAGE109') end
        local receipts=table.clone(expected109)
        local prior=receipts[id]
        local function persist_receipts79()
            if menu_scope and not menu_scope.account_current88() or not current109() then return false end
            if not Safety.commit_cleanup_rows97(mod,expected109,receipts) then return false end
            expected109=table.clone(receipts)
            return true
        end
        local function clear_receipt79(receipt)
            receipts[id]=nil
            if persist_receipts79() then return true end
            receipts[id]=receipt
            return false
        end
        local function verify(receipt, native_result, before_map)
            if receipt.reason=="UNRELATED_GEAR_MISSING" then return reject(receipt.reason) end
            return mastery_gear64(character_id,menu_scope,true):next(function(fresh)
                local after=index_gear(fresh)
                if not after then return reject("MASTERY_GEAR_READBACK_UNREADABLE") end
                if before_map then
                    for other in pairs(before_map) do
                        if other~=id and not after[other] then
                            receipt.reason="UNRELATED_GEAR_MISSING";persist_receipts79()
                            return reject(receipt.reason)
                        end
                    end
                end
                if after[id] then return reject("MASTERY_ACK_WITHOUT_GEAR_REMOVAL") end
                receipt.gear_absence64=true
                if not persist_receipts79() then return reject('MASTERY_ABSENCE_RECEIPT_PERSIST_FAILED64') end
                local xp_read88=read63(mastery,pattern)
                if menu_scope then xp_read88=menu_scope.read88(xp_read88,"extraction_xp",true) end
                return xp_read88:next(function(current)
                    local xp=tonumber(type(current)=="table" and current.current_xp)
                    local amount=tonumber(receipt.amount)
                    if not xp or xp~=xp or xp==math.huge or not amount or amount<=0
                        or xp<receipt.baseline_xp+amount then
                        return reject("MASTERY_XP_READBACK_UNCONFIRMED")
                    end
                    receipt.xp_readback63=xp
                    if not persist_receipts79() then return reject("MASTERY_XP_RECEIPT_PERSIST_FAILED63") end
                    local function earned(data)
                        if type(data)~="table" or data.mastery_id~=pattern or type(data.claimed_level)~="number" or type(data.milestones)~="table" then return nil end
                        local ok,first,last=pcall(Mastery63.get_levels_to_claim,data,data.current_xp)
                        local good,rewards=pcall(Mastery63.get_unclaimed_rewards,data)
                        if not ok or type(first)~="number" or type(last)~="number" or not good or type(rewards)~="table" then return nil end
                        return first<=last or next(rewards)~=nil
                    end
                    local pending=earned(current)
                    if pending==nil then return reject("MASTERY_EARNED_STATE_UNKNOWN63") end
                    if menu_scope and not menu_scope.valid() then return reject("MASTERY_CLAIM_OWNER_CONTEXT_CHANGED63") end
                    -- Even a no-reward snapshot requires the guarded fresh
                    -- track-state witness. Native fallback reads cannot settle.
                    if type(claim63)~="function" then return reject("MASTERY_CLAIM_OWNER_UNAVAILABLE63") end
                    local claim=claim63(mastery,current)
                    if not claim or type(claim.next)~="function" then return reject("MASTERY_CLAIM_RESULT_UNKNOWN63") end
                    return claim:next(function(actual)
                        if earned(actual)~=false or not tonumber(actual.current_xp) or actual.current_xp<xp then return reject("MASTERY_REWARD_READBACK_UNCONFIRMED63") end
                        local cap_ok,cap=pcall(Mastery63.get_current_expertise_cap,actual)
                        if not cap_ok or type(cap)~="number" or cap<0 or cap>=math.huge then return reject("MASTERY_CAP_READBACK_UNKNOWN63") end
                        if type(mod.info)=="function" then mod:info("MASTERY63 family=%s state=EXTRACTION_XP_REWARDS_CAP_CONFIRMED claimed=%d cap=%d",pattern,actual.claimed_level,cap) end
                        receipt.claimed_level64=actual.claimed_level;receipt.power_cap64=cap
                        if not persist_receipts79() then return reject('MASTERY_CAP_RECEIPT_PERSIST_FAILED64') end
                        return mastery_gear64(character_id,menu_scope,true):next(function(final_raw)
                        if menu_scope and not menu_scope.account_current88() then return reject('MASTERY_FINAL_CONTEXT_CHANGED88') end
                        local final=index_gear(final_raw)
                        if not final or final[id] then return reject('MASTERY_FINAL_ABSENCE_UNKNOWN64') end
                        local intents=setting(mod,'_betterinventory_migration32')
                        local plan=type(intents)=='table' and intents[id]
                        if plan then
                            if type(plan)~='table' or plan.owner~=character_id or plan.old~=id or not identity(plan.new) then return reject('MIGRATION_SETTLEMENT_CONTEXT_UNKNOWN61') end
                            local updated=copy_map(intents);local record=copy_map(plan)
                            record.extraction61={owner=character_id,gear=id,pattern=pattern,before=receipt.baseline_xp,after=xp,amount=amount,claimed_level=actual.claimed_level,power_cap63=cap}
                            if plan.progression61 then
                                local route=plan.progression61
                                local links=Safety.progression_links61(mod)
                                local link=links and links[id]
                                if not link or link.owner~=character_id or link.new~=plan.new or link.intent~=route.intent
                                    or link.pattern~=pattern or link.template~=route.template or link.wave~=route.wave
                                    or route.transaction79 and route.transaction79~=link.native_transaction_id
                                    or link.linked72 and (route.acquired72~=link.acquired or not table.equals(route.linked72,link.linked72)) then
                                    return reject('MIGRATION_SETTLEMENT_ROUTE_UNKNOWN79')
                                end
                                record.extraction61.keeper79=link.new
                                record.extraction61.intent79=link.intent
                                record.extraction61.transaction79=link.native_transaction_id
                            end
                            updated[id]=record
                            -- A linked route nests steps below depth four. Use
                            -- the same bounded depth as the migration owner and
                            -- require durable disk equality before dropping ACK.
                            if not persist(mod,'_betterinventory_migration32',updated,12)
                                or not Safety.flush_setting72(mod,'_betterinventory_migration32',updated) then
                                return reject('MIGRATION_SETTLEMENT_PERSIST_FAILED61')
                            end
                        end
                        if not clear_receipt79(receipt) then return reject("MASTERY_SETTLEMENT_PERSIST_FAILED") end
                        if type(mod.info)=='function' then
                            pcall(mod.info,mod,'%s',string.format('TRANSACTION58 action=MASTERY state=ACK_ABSENCE_XP_CONFIRMED owner=%s gear=%s family=%s native_xp=%s xp_before=%s xp_after=%s recovered=%s',
                                audit_field58(character_id),audit_field58(id),audit_field58(pattern),audit_field58(amount),audit_field58(receipt.baseline_xp),audit_field58(xp),tostring(native_result==nil)))
                        end
                        return {completed=true,operation="MASTERY_SACRIFICE",gear_id=id,
                            native_ack=true,gear_absent=true,xp_before=receipt.baseline_xp,
                            xp_after=xp,native_xp=amount,recovered=native_result==nil,claimed_level=actual.claimed_level,power_cap63=cap}
                        end)
                    end)
                end)
            end)
        end
        if prior then
            if type(prior)~="table" or prior.operation~="MASTERY"
                or prior.character_id~=character_id or prior.pattern~=pattern
                or type(prior.baseline_xp)~="number" or prior.baseline_xp<0
                or prior.baseline_xp~=prior.baseline_xp or prior.baseline_xp==math.huge then
                return reject("MASTERY_RECEIPT_CONTEXT_UNKNOWN")
            end
            if before[id] or prior.status~="EXTRACT_ACKNOWLEDGED" then
                return reject("MASTERY_PENDING_READBACK_NO_RESEND")
            end
            return verify(prior,nil)
        end
        local count=0
        local target_ok,target_category=pcall(Mastery63.get_pattern_id_to_category_id,pattern)
        for receipt_id,receipt in pairs(receipts) do
            count=count+1
            if type(receipt)=="table" and receipt.operation=="MASTERY" then
                -- The previous extraction changes one gear UUID and its
                -- native track. A separate verified track cannot reconcile it.
                local ok,category=pcall(Mastery63.get_pattern_id_to_category_id,receipt.pattern)
                if receipt_id==id or not target_ok or type(target_category)~='string' or target_category==''
                    or not ok or type(category)~='string' or category=='' or category==target_category then
                    return reject("MASTERY_ACCOUNT_RECONCILIATION_REQUIRED")
                end
            end
        end
        if count>=128 then return reject("MASTERY_RECEIPT_CAPACITY") end
        local raw=before[id]
        if not raw or raw.characterId~=character_id then
            return reject("MASTERY_GEAR_OWNER_UNVERIFIED")
        end
        if raw.characterId~=nil and raw.character_id~=nil and raw.characterId~=raw.character_id then
            return reject('MASTERY_GEAR_OWNER_UNVERIFIED')
        end
        local reason=Safety.protected_reason(mod,character_id,id,raw,false,migration32,menu_scope)
        if reason then return reject(reason) end
        local checked,allowed,why=pcall(owner_revalidate,{id},before)
        if not checked or allowed~=true then return reject(why or "MASTERY_OWNER_REVALIDATION_FAILED") end
        local strict_read88=read63(mastery,pattern)
        if menu_scope then strict_read88=menu_scope.read88(strict_read88,"extraction_baseline") end
        return strict_read88:next(function(live)
        if menu_scope and not menu_scope.valid() then return reject("MASTERY_PRE_DISPATCH_CONTEXT_CHANGED88") end
        local xp=type(live)=='table' and live.current_xp
        if type(xp)~='number' or xp~=baseline or live.mastery_id~=pattern then return reject('MASTERY_STRICT_BASELINE_CHANGED101') end
        local ok,first,last=pcall(Mastery63.get_levels_to_claim,live,xp)
        local good,rewards=pcall(Mastery63.get_unclaimed_rewards,live)
        if not ok or not good or type(first)~='number' or type(last)~='number' or type(rewards)~='table'
            or first<=last or next(rewards)~=nil then return reject('MASTERY_EARNED_REWARD_BEFORE_EXTRACTION64') end
        baseline=xp
        if candidate.proof119 then
            candidate.proof119.live119=live
            if not mod.proof_live119(candidate.proof119) then return reject('COMPOSITE_TRACK_CHANGED119') end
        end
        if type(mod.refresh_disposal111)~='function' then return reject('EXTRACTION_REFERENCE_PORT_UNKNOWN111') end
        return mod.refresh_disposal111(character_id,before,menu_scope,migration32):next(function(refs_ok)
        if not refs_ok or not current109() then return reject('EXTRACTION_NATIVE_REFERENCE_CHANGED111') end
        local retained114=not migration32 and type(candidate.keeper_gear_id101)=='string' and candidate.keeper_gear_id101~=id
        local conflict109=mod.disposal_block109('XP',character_id,{id},before,migration32,retained114)
        if conflict109 or not current109() then return reject(conflict109 or 'EXTRACT_SCOPE_CHANGED109') end
        local receipt={operation="MASTERY",status="EXTRACT_PENDING",character_id=character_id,
            pattern=pattern,baseline_xp=baseline}
        if menu_scope and not menu_scope.begin_mutation88('EXTRACTION_DURABLE_INTENT') then return reject('MASTERY_INTENT_CONTEXT_CHANGED88') end
        receipts[id]=receipt
        if not persist_receipts79() then return reject("MASTERY_INTENT_PERSIST_FAILED") end
        reason=Safety.protected_reason(mod,character_id,id,raw,false,migration32,menu_scope)
        checked,allowed,why=pcall(owner_revalidate,{id},before)
        if reason or not checked or allowed~=true then
            clear_receipt79(receipt)
            return reject(reason or why or "MASTERY_OWNER_CHANGED_BEFORE_DISPATCH")
        end
        if migration32 and type(mod.info)=="function" then
            mod:info("ROUTE32 route=MASTERY state=NATIVE_DISPATCH gear=%s",id)
        end
        conflict109=mod.disposal_block109('XP',character_id,{id},before,migration32,retained114)
        if conflict109 or not current109() then
            clear_receipt79(receipt)
            return reject(conflict109 or 'EXTRACT_SCOPE_CHANGED109')
        end
        local ok,native=pcall(dispatch_owned,menu_scope,function()return crafting:extract_weapon_mastery(pattern,{id})end,mod)
        if not ok or not native or type(native.next)~="function" or type(native.catch)~="function" then
            return reject("MASTERY_NATIVE_RESULT_UNKNOWN")
        end
        return native:next(function(result)
            local amount=tonumber(type(result)=="table" and result.amount)
            local ids=type(result)=='table' and result.gear_ids
            local acknowledged=type(ids)=='table' and #ids==1 and ids[1]==id
            if acknowledged then for k in pairs(ids) do if k~=1 then acknowledged=false;break end end end
            if not amount or amount<=0 or amount~=amount or amount==math.huge or not acknowledged then
                return reject("MASTERY_NATIVE_ACK_UNCONFIRMED")
            end
            receipt.status="EXTRACT_ACKNOWLEDGED";receipt.amount=amount
            if not persist_receipts79() then return reject("MASTERY_ACK_PERSIST_FAILED") end
            -- Authoritative gear absence and actual XP precede earned claims.
            -- Do not use a stale pre-extraction snapshot plus projected XP.
            return verify(receipt,result,before)
        end)
        end)
        end)
    end)
end

-- Reconcile acknowledged extraction by GETs, then settle earned claims. A removed item
-- is no longer in the surplus queue, so recovery cannot depend on seeing it
-- there again. Unacknowledged requests and collateral loss remain explicit.
function Safety.reconcile_mastery(mod,gear,crafting,mastery,character_id,menu_scope,claim63,read63)
    local receipts=setting(mod,RECEIPTS)
    local rows={}
    for id,receipt in pairs(type(receipts)=="table" and receipts or {}) do
        if type(receipt)=="table" and receipt.operation=="MASTERY" then
            rows[#rows+1]={id=id,receipt=receipt}
        end
    end
    table.sort(rows,function(a,b)return tostring(a.id)<tostring(b.id)end)
    local result={settled=0,pending=0}
    local chain=Promise.resolved()
    for index,row in ipairs(rows) do
        if index>Safety.max_batch then result.pending=result.pending+1
        else
            chain=chain:next(function()
                local r=row.receipt
                if r.character_id~=character_id or r.status~="EXTRACT_ACKNOWLEDGED"
                    or r.reason=="UNRELATED_GEAR_MISSING" then
                    result.pending=result.pending+1;return
                end
                return Safety.extract_verified(mod,gear,crafting,mastery,character_id,
                    {gear_id=row.id,parent_pattern=r.pattern},{current_xp=r.baseline_xp},
                    function()return false,"RECOVERY_NO_EXTRACTION_REPLAY"end,nil,menu_scope,claim63,read63):next(function(done)
                        if done and done.completed then result.settled=result.settled+1
                        else result.pending=result.pending+1 end
                    end):catch(function()result.pending=result.pending+1 end)
            end)
        end
    end
    return chain:next(function()return result end)
end
return Safety
