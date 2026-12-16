local Reporting = {}
local wallet_generation = 0
local sequence = 0
local mutation_pending
local labels = {
    purchase="ZAKUP", discard="SPRZEDAZ_DISCARD", sacrifice="MASTERY_SACRIFICE",
    empower="EMPOWER", rarity="ULEPSZENIE_RZADKOSCI", prepare="PRZYGOTOWANIE_MASTERY",
    curio="KONSEKRACJA_CURIO", claim="MASTERY_ODBIOR", points="MASTERY_BLOGOSLAWIENIE",
    build="CRAFTING_BUILD", mark="ZMIANA_MK", equip="ZMIANA_WYPOSAZENIA",
    preset="ZMIANA_PRESETU", favorite="ULUBIONE", favorite_move="PRZENIESIENIE_ULUBIONEGO",
    reservation="PRZENIESIENIE_REZERWACJI",
}
local native_kinds = {
    ["store.purchase_item"]="purchase", ["store.purchase_item_with_wallet"]="purchase",
    ["crafting.add_weapon_expertise"]="empower", ["crafting.extract_weapon_mastery"]="sacrifice",
    ["crafting.replace_perk_in_weapon"]="build", ["crafting.replace_trait_in_weapon"]="build",
    ["crafting.upgrade_weapon_rarity"]="rarity", ["crafting.upgrade_gadget_rarity"]="curio",
    ["mastery.claim_level"]="claim", ["mastery.purchase_traits"]="points",
    ["mastery.switch_mark"]="mark", ["gear.delete_gear_batch"]="discard",
    ["profiles.equip_items_in_slots"]="equip",
}
local currency_operations={purchase=true,discard=true,sacrifice=true,empower=true,rarity=true,prepare=true,curio=true,build=true,claim=true}
local currencies={"credits","marks","plasteel","diamantine"}
local function member(t,k)
    if type(t)=="table" then return rawget(t,k) end
end
local function scalar(v)
    if type(v)=="string" then return v:gsub("[%c]"," "):sub(1,600) end
    if type(v)=="number" or type(v)=="boolean" then return tostring(v) end
end
local function safe_key(k)
    return type(k)=="string" and k~="__locals" and k~="__traceback" and k~="__context" and k~="__fatal_message"
        and not k:lower():find("token",1,true)
        and not k:lower():find("authorization",1,true) and not k:lower():find("password",1,true)
        and not k:lower():find("secret",1,true) and not k:lower():find("cookie",1,true)
        and not k:lower():find("header",1,true)
end
local function describe(v,depth,seen)
    local value=scalar(v)
    if value then return value end
    if type(v)~="table" then return v==nil and "nil" or type(v) end
    if depth<=0 or seen[v] then return "<table>" end
    seen[v]=true
    local parts={}
    for k,item in pairs(v) do
        if #parts>=20 then parts[#parts+1]="[truncated]"; break end
        if safe_key(k) or type(k)=="number" then
            parts[#parts+1]=tostring(k)..":"..describe(item,depth-1,seen)
        end
    end
    table.sort(parts)
    seen[v]=nil
    return "{"..table.concat(parts,",").."}"
end
-- Native Promise.run attaches the actual message/description alongside
-- __traceback and __locals. Report the reason first, not the debug dumps.
local function clean_error_string(v)
    if type(v)~="string" then return scalar(v) end
    local inner=v:match("<<Promise Error>>%s*(.-)%s*<</Promise Error>>")
    if inner then v=inner end
    for _,marker in ipairs({"<<Promise Stack>>","<<Promise Locals>>","<<Promise Context>>"}) do
        local pos=v:find(marker,1,true)
        if pos then v=v:sub(1,pos-1) end
    end
    v=v:gsub("[%c]"," "):gsub("^%s+",""):gsub("%s+$","")
    if v=="" then return nil end
    return v:sub(1,600)
end
local function error_reason(err,depth,seen)
    if type(err)~="table" then return clean_error_string(err) end
    if depth<=0 or seen[err] then return nil end
    seen[err]=true
    local code=clean_error_string(member(err,"code") or member(err,"errorCode") or member(err,"error_code"))
    local status=clean_error_string(member(err,"statusCode") or member(err,"http_status") or member(err,"status"))
    local reason
    for _,key in ipairs({"description","message","reason","error","cause","details","response","body","data","value","__error","__message","__reason",1}) do
        local child=member(err,key)
        if child~=nil then reason=error_reason(child,depth-1,seen) end
        if reason and reason~="" then break end
    end
    seen[err]=nil
    local parts={}
    if code then parts[#parts+1]="code="..code end
    if status then parts[#parts+1]="status="..status end
    if reason then parts[#parts+1]=reason end
    return #parts>0 and table.concat(parts," | ") or nil
end
function Reporting.error_text(err)
    local ok,value=pcall(function()
        local reason=error_reason(err,5,{})
        if reason then return reason end
        return describe(err,3,{})
    end)
    return ok and value:sub(1,600) or "error details unavailable"
end
local function emit(mod,level,prefix,fields)
    pcall(function()
        local parts={}
        for k,v in pairs(fields or {}) do
            if v~=nil then
                local value=scalar(v) or describe(v,2,{})
                parts[#parts+1]=tostring(k).."="..string.format("%q",value:sub(1,1400))
            end
        end
        table.sort(parts)
        local logger=mod and mod[level]
        if type(logger)=="function" then logger(mod,"%s",prefix.." "..table.concat(parts," ")) end
    end)
end
local profiles_by_id = {}
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,value=pcall(fn,...)
    if ok then return value end
end
local function text_value(v)
    if type(v)=="string" and v~="" and v~="?" and v~="n/a" and v~="-" and not v:find("<",1,true) then return v end
end
local function merge(dst,src)
    for k,v in pairs(src or {}) do if v~=nil then dst[k]=v end end
    return dst
end
local function profile_details(p)
    if type(p)~="table" then return {} end
    local arch=p.archetype
    local key=type(arch)=="table" and arch.name or arch
    local class=text_value(p.class_name) or (type(arch)=="table" and text_value(safe(Localize,arch.archetype_name)))
    if not class and type(key)=="string" then
        class=({cryptic="Skitarius",adamant="Arbites",broker="Hive Scum",dauntless="Dauntless",ogryn="Ogryn",psyker="Psyker",veteran="Veteran",zealot="Zealot"})[key] or key
    end
    return {character=text_value(p.character_name) or text_value(p.name),class=class,archetype=key}
end
function Reporting.cache_profiles(profiles)
    pcall(function()
        local fresh={}
        for _,p in ipairs(profiles or {}) do
            if type(p)=="table" and type(p.character_id)=="string" then fresh[p.character_id]=profile_details(p) end
        end
        profiles_by_id=fresh
    end)
end
local function actor_fields(fields)
    local id=fields.character_id
    local p=type(id)=="string" and profiles_by_id[id] or nil
    if not p and type(id)=="string" then
        local player=Managers and Managers.player and safe(Managers.player.local_player,Managers.player,1)
        if player and safe(player.character_id,player)==id then p=profile_details(safe(player.profile,player)) end
    end
    fields.character=text_value(fields.character)
    fields.class=text_value(fields.class)
    if p then
        fields.character=fields.character or p.character
        fields.class=fields.class or p.class
        fields.archetype=fields.archetype or p.archetype
    end
    if fields.character then fields.actor=fields.character.."("..(fields.class or "UNKNOWN_CLASS")..")"
    elseif id then fields.actor="UNKNOWN_CHARACTER("..tostring(id)..")"
    elseif fields.scope=="account_mastery" then fields.actor="KONTO(Mastery wspolne)"
    else fields.actor="UNKNOWN_CHARACTER" end
    return fields
end
function Reporting.item_fields(item,master_id)
    local ok,f=pcall(function()
        local master=safe(require,"scripts/backend/master_items")
        local items=safe(require,"scripts/utilities/items")
        if type(item)~="table" and type(master_id)=="string" and master then item=safe(master.get_item,master_id) end
        if type(item)~="table" then return {item=master_id,item_id=master_id} end
        local id=item.name or item.id or master_id
        local name=items and text_value(safe(items.display_name,item))
        local mark=items and text_value(safe(items.weapon_lore_mark_name,item))
        if not mark and type(item.weapon_mark_display_name)=="table" then mark=text_value(safe(Localize,item.weapon_mark_display_name.loc_id)) end
        if not name or name:find("n/a",1,true) then
            name=text_value(safe(Localize,item.display_name)) or id or item.weapon_template
        end
        return {item=name,item_id=id,template=item.weapon_template,mk=mark,item_type=item.item_type}
    end)
    return ok and f or {item=master_id,item_id=master_id}
end
function Reporting.trait_name(id,tier,group,label,lerp_value)
    local ok,name=pcall(function()
        local master=safe(require,"scripts/backend/master_items")
        local items=safe(require,"scripts/utilities/items")
        local definition=type(id)=="string" and master and safe(master.get_item,id)
        if definition and items then
            if group=="perks" or definition.item_type=="PERK" then
                local description=text_value(safe(items.trait_description,definition,tonumber(tier),tonumber(lerp_value) or 1))
                if description and description~=id then return description end
            end
            local localized=text_value(safe(items.display_name,definition)) or text_value(safe(Localize,definition.display_name))
            if localized and localized~=id then return localized end
        end
        return text_value(label) or id
    end)
    return ok and name or text_value(label) or id
end
function Reporting.capture_before(action)
    pcall(function()
        if action.kind~="build" or not action.entry or not action.entry.item then return end
        -- MasterItems instances expose properties through __index, not rawget.
        local group=action.entry.item[action.group]
        local previous=type(group)=="table" and group[action.index]
        if type(previous)=="table" then
            action._bi_report_before_trait={id=previous.id,tier=previous.rarity,
                name=Reporting.trait_name(previous.id,previous.rarity,action.group,nil,previous.value)}
        end
    end)
end
function Reporting.capture_after(action,item)
    pcall(function()
        local f=Reporting.item_fields(item)
        local items=safe(require,"scripts/utilities/items")
        f.rarity=tonumber(item.rarity)
        f.power=items and safe(items.expertise_level,item,true)
        if action.kind=="build" then
            local group=item[action.group]
            local actual=type(group)=="table" and group[action.index]
            if type(actual)=="table" then
                f.trait=actual.id
                f.tier=actual.rarity
                f.trait_name=Reporting.trait_name(f.trait,f.tier,action.group,nil,actual.value)
            end
        end
        action._bi_report_after=f
    end)
end
local function currency_text(value)
    if type(value)~="table" then return nil end
    local parts={}
    for _,k in ipairs(currencies) do if type(value[k])=="number" then parts[#parts+1]=tostring(value[k]).." "..k end end
    return #parts>0 and table.concat(parts," + ") or nil
end
local function operation_summary(fields)
    local parts={fields.actor,fields.action}
    if fields.item then parts[#parts+1]=fields.item end
    if fields.mk then parts[#parts+1]="Mk="..fields.mk end
    if fields.action=="ZMIANA_MK" then
        parts[#parts+1]="Mk -> "..(fields.mk_after or fields.mk_target or fields.target_template or "UNKNOWN")
    end
    if fields.action=="ZMIANA_MK" then
        local target=fields.item_after or fields.item_target
        if target and target~=fields.item then parts[#parts+1]="-> "..target end
    elseif fields.replacement_gear_id then
        if fields.slot then parts[#parts+1]="slot="..tostring(fields.slot) end
        local target=fields.item_target or fields.replacement_gear_id
        local target_mk=fields.mk_target and " ("..fields.mk_target..")" or ""
        parts[#parts+1]=(fields.event=="CONFIRMED" and "-> " or "cel: ")..target..target_mk
        if fields.power_before and fields.target_power then
            parts[#parts+1]="Power "..tostring(fields.power_before).." -> "..tostring(fields.target_power)
        end
    end
    if fields.action=="EMPOWER" and fields.power_before and (fields.power_after or fields.target) then
        parts[#parts+1]="Power "..tostring(fields.power_before).." -> "..tostring(fields.power_after or fields.target)
    end
    if fields.rarity_before and (fields.rarity_target or fields.rarity_after and fields.rarity_after~=fields.rarity_before) then
        parts[#parts+1]="rarity "..tostring(fields.rarity_before).." -> "..tostring(fields.rarity_after or fields.rarity_target)
    end
    if fields.power and not fields.power_before then parts[#parts+1]="Power="..tostring(fields.power) end
    if fields.rarity and not fields.rarity_before then parts[#parts+1]="rarity="..tostring(fields.rarity) end
    if fields.store then parts[#parts+1]=fields.store end
    local paid=currency_text(fields.actual_cost)
    local quote=currency_text(fields.planned_cost or fields.cost)
    if paid then parts[#parts+1]="zaplacono: "..paid
    elseif fields.price~=nil then parts[#parts+1]="cena oferty: "..tostring(fields.price).." "..tostring(fields.currency or "UNKNOWN")
    elseif quote then parts[#parts+1]="koszt receptury: "..quote end
    local rewards=currency_text(fields.rewards)
    if rewards then parts[#parts+1]="zwrot: "..rewards
    elseif fields.action=="SPRZEDAZ_DISCARD" and (fields.event=="CONFIRMED" or fields.event=="NATIVE_RESPONSE") then parts[#parts+1]="zwrot: UNKNOWN" end
    if fields.xp then parts[#parts+1]="Mastery XP: "..tostring(fields.xp) end
    if fields.mastery then parts[#parts+1]="mastery="..tostring(fields.mastery) end
    if fields.claim_level then parts[#parts+1]="poziom="..tostring(fields.claim_level) end
    if fields.trait then
        if fields.build_operation then
            parts[#parts+1]=fields.build_operation
            if fields.trait_previous then
                parts[#parts+1]="stara: "..tostring(fields.trait_previous_name or fields.trait_previous).." tier="..tostring(fields.tier_previous or "UNKNOWN")
            end
            local actual=fields.event=="CONFIRMED" and fields.trait_after
            local name=actual and (fields.trait_after_name or actual) or (fields.trait_name or fields.trait)
            local tier=actual and fields.tier_after or fields.tier
            parts[#parts+1]=(actual and "nowa: " or "cel: ")..tostring(name).." tier="..tostring(tier or "UNKNOWN")
        else
            parts[#parts+1]="cecha="..tostring(fields.trait_name or fields.trait).." tier="..tostring(fields.tier or "UNKNOWN")
        end
    end
    if fields.mastery_points_cost then parts[#parts+1]="punkty Mastery="..tostring(fields.mastery_points_cost) end
    if fields.reason then parts[#parts+1]="powod="..tostring(fields.reason) end
    parts[#parts+1]=fields.event
    return table.concat(parts," | ")
end
function Reporting.set_pending_check(check)
    mutation_pending=check
end
function Reporting.wallet_dirty()
    wallet_generation=wallet_generation+1
end
function Reporting.event(mod,event,kind,fields)
    pcall(function()
        fields=fields or {}
        fields.event=event
        fields.action=labels[kind] or kind
        actor_fields(fields)
        fields.summary=operation_summary(fields)
        if event=="CONFIRMED" or event=="UNCONFIRMED" or event=="FAILED" or event=="NATIVE_RESPONSE" then
            if currency_operations[kind] then Reporting.wallet_dirty() end
        end
        emit(mod,(event=="FAILED" or event=="UNCONFIRMED" or event=="NOT_DISPATCHED") and "warning" or "info","BI_OPERATION",fields)
    end)
end
function Reporting.costs(costs)
    local out={}
    if type(costs)=="table" then
        for k,v in pairs(costs) do
            if type(v)=="table" then
                local currency=member(v,"type") or member(v,"currency")
                local amount=tonumber(member(v,"amount"))
                if currency and amount then out[currency]=(out[currency] or 0)+amount end
            elseif type(k)=="string" and type(v)=="number" then out[k]=v end
        end
    end
    return next(out) and out or nil
end
function Reporting.policy_fields(a,result)
    local e=a.entry or {}
    local fields={source="automatic_policy",gear_id=a.id,character_id=a.owner,
        template=e.template,rarity_before=e.rarity,power_before=e.power,
        mastery=a.track,target=a.target,mark=a.mark,slot=a.slot,group=a.group,index=a.index,
        trait=a.trait_id or member(a.value,"id"),tier=a.tier or member(a.value,"rarity"),
        planned_cost=Reporting.costs(a.cost),claim_kind=member(a.claim,"kind"),
        claim_level=member(a.claim,"index") or member(a.claim,"level") or member(a.claim,"tier"),
        reward_id=member(a.claim,"reward")}
    merge(fields,profile_details(e.profile))
    merge(fields,Reporting.item_fields(e.item,e.template))
    if a.kind=="claim" or a.kind=="points" then fields.scope="account_mastery" end
    if fields.trait then
        fields.trait_name=Reporting.trait_name(fields.trait,fields.tier,a.group,member(a.value,"label"))
    end
    if a.kind=="build" then
        fields.build_operation=a.group=="perks" and "ZMIANA_ATUTU" or "ZMIANA_BLOGOSLAWIENSTWA"
        local previous=a._bi_report_before_trait
        if previous then
            fields.trait_previous=previous.id
            fields.tier_previous=previous.tier
            fields.trait_previous_name=previous.name
        end
    end
    if (a.kind=="preset" or a.kind=="equip" or a.kind=="favorite_move" or a.kind=="reservation") and a.target then
        fields.replacement_gear_id=a.target
        local replacement=a.replacement
        if type(replacement)=="table" and replacement.gear_id==a.target then
            local target=Reporting.item_fields(replacement.item)
            fields.item_target=target.item; fields.mk_target=target.mk; fields.item_target_id=target.item_id
            fields.template_target=target.template; fields.target_power=replacement.power; fields.target_rarity=replacement.rarity
        end
    end
    fields.mastery_points_cost=a._bi_report_points_cost
    if e.shared then fields.scope="shared_item_policy_context" end
    if a.kind=="mark" then
        local target=Reporting.item_fields(nil,a.mark)
        fields.item_target=target.item; fields.mk_target=target.mk; fields.target_template=a.target
    end
    local after=a._bi_report_after
    if after then
        fields.item_after=after.item; fields.mk_after=after.mk; fields.template_after=after.template
        fields.power_after=after.power; fields.rarity_after=after.rarity
        fields.trait_after=after.trait; fields.tier_after=after.tier; fields.trait_after_name=after.trait_name
    end
    if a.kind=="rarity" or a.kind=="prepare" then fields.rarity_target=type(e.rarity)=="number" and e.rarity+1 or nil end
    if a.kind=="sacrifice" then fields.xp=member(result,"amount") end
    if a.kind=="discard" and type(result)=="table" then
        for _,op in pairs(result) do
            if member(op,"gearId")==a.id and not member(op,"error") then fields.rewards=Reporting.costs(member(op,"rewards")) end
        end
    end
    return fields
end
function Reporting.policy(mod,event,a,result,err,stage)
    pcall(function()
        local fields=Reporting.policy_fields(a,result)
        fields.stage=stage
        if err~=nil then fields.reason=Reporting.error_text(err)
        elseif event=="UNCONFIRMED" then fields.reason="requested effect not confirmed by existing readback" end
        Reporting.event(mod,event,a.kind,fields)
    end)
end
function Reporting.purchase(mod,event,candidate,id,err,result,row)
    pcall(function()
        local fields={source="automatic_buyer",store=({credit="Armoury",credit_goods="Brunt",mark="Melk"})[candidate.store_kind] or candidate.store_kind,
            catalogue=candidate.store_catalogue,offer_id=candidate.offer_id,character=candidate.character_name,
            class=candidate.class_name,archetype=candidate.archetype,character_id=candidate.character_id,gear_id=id,
            item=candidate.weapon_name or candidate.master_id,master_id=candidate.master_id,purpose=candidate.kind,variant=candidate.primary_trait,
            rarity=candidate.rarity,power=candidate.item_level,price=candidate.price,currency=candidate.currency,
            reason=err~=nil and Reporting.error_text(err) or nil}
        local master=safe(require,"scripts/backend/master_items")
        local item=row and master and safe(master.get_item_instance,row,id) or candidate.item or candidate.store_item
        merge(fields,Reporting.item_fields(item,candidate.master_id))
        if item then
            local items=safe(require,"scripts/utilities/items")
            fields.rarity=tonumber(item.rarity) or fields.rarity
            fields.power=items and safe(items.expertise_level,item,true) or fields.power
        end
        local amount=member(result,"amount")
        local paid=member(amount,"amount")
        local currency=member(amount,"type") or candidate.currency
        if type(paid)=="number" and paid>=0 and paid<math.huge and type(currency)=="string" then fields.actual_cost={[currency]=paid} end
        Reporting.event(mod,event,"purchase",fields)
    end)
end
local function native_fields(kind,args)
    local a,b,c,d=args[1],args[2],args[3],args[4]
    local f={method=kind}
    if kind:find("store.",1,true)==1 then
        local front=member(a,"_store_front")
        local price=member(member(a,"price"),"amount")
        local description=member(a,"description")
        f.store=member(member(front,"data"),"name")
        f.character_id=member(front,"character_id")
        f.offer_id=member(a,"offerId") or member(member(a,"price"),"id")
        f.item=member(description,"id") or member(description,"masterId")
        f.price=member(price,"amount"); f.currency=member(price,"type")
    elseif kind=="crafting.extract_weapon_mastery" then f.mastery=a; f.gear_ids=b
    elseif kind=="gear.delete_gear_batch" then f.gear_ids=a
    elseif kind=="mastery.claim_level" then f.mastery=member(a,"mastery_id"); f.level=b
    elseif kind=="mastery.purchase_traits" then f.mastery=a; f.traits=b
    elseif kind=="profiles.equip_items_in_slots" then f.character_id=a; f.slots=b
    else
        f.gear_id=a
        if kind=="crafting.add_weapon_expertise" then f.native_expertise=b; f.cost=Reporting.costs(c)
        elseif kind=="crafting.replace_perk_in_weapon" or kind=="crafting.replace_trait_in_weapon" then
            f.index=b; f.trait=c
            local group=kind=="crafting.replace_perk_in_weapon" and "perks" or "traits"
            -- Native signatures differ: perk(gear,index,id,costs,tier),
            -- blessing(gear,index,id,tier,costs).
            if group=="perks" then f.tier=args[5] else f.tier=d end
            f.trait_name=Reporting.trait_name(f.trait,f.tier,group)
        elseif kind=="mastery.switch_mark" then f.mark=b
        else f.cost=Reporting.costs(b) end
    end
    return f
end
-- Observe only the returned native promise. No wrapper is returned to the caller,
-- no mutation is retried and no response is interpreted as readback confirmation.
function Reporting.observe_native(mod,kind,owned,result,...)
    local args={...}
    pcall(function()
        local action=native_kinds[kind]
        if not action or type(result)~="table" or type(result.next)~="function" then return end
        sequence=sequence+1
        local f=native_fields(kind,args)
        f.native_id=sequence; f.action=labels[action]; f.source=owned and "owned_native" or "game_or_unowned_native"
        f.event="NATIVE_REQUEST"
        emit(mod,"info","BI_NATIVE",f)
        result:next(function(value)
            pcall(function()
                f.event="NATIVE_RESPONSE"
                f.result_type=type(value)
                if type(value)=="table" then
                    if type(value.items)=="table" then
                        local ids={}
                        for _,item in ipairs(value.items) do
                            local id=member(item,"uuid") or member(item,"gearId") or member(item,"gear_id")
                            if id then ids[#ids+1]=id end
                        end
                        f.gear_ids_returned=ids; f.result_count=#value.items
                        if action=="purchase" then f.actual_cost=Reporting.costs({value.amount}) end
                    end
                    if action=="sacrifice" then
                        f.xp=value.amount or member(value.details,"amounts"); f.gear_ids_returned=value.gear_ids or value.gearIds
                    elseif action=="discard" then
                        local results={}
                        for _,op in ipairs(value) do
                            if type(op)=="table" then
                                local detail={gear_id=op.gearId,rewards=Reporting.costs(op.rewards),error=op.error and Reporting.error_text(op.error) or nil}
                                results[#results+1]=detail
                                emit(mod,op.error and "warning" or "info","BI_NATIVE_ITEM",{event="NATIVE_RESPONSE_ITEM",native_id=f.native_id,action=f.action,gear_id=detail.gear_id,rewards=detail.rewards,reason=detail.error})
                            end
                        end
                        f.result_count=#results; f.results=results
                    elseif action=="points" then f.failed_traits=value; f.failed_count=#value end
                    if value.error or value.code or value.description then f.response_detail=Reporting.error_text({error=value.error,code=value.code,description=value.description}) end
                end
                if currency_operations[action] then Reporting.wallet_dirty() end
                emit(mod,"info","BI_NATIVE",f)
            end)
        end,function(err)
            pcall(function()
                f.event="NATIVE_ERROR"; f.reason=Reporting.error_text(err)
                if currency_operations[action] then Reporting.wallet_dirty() end
                emit(mod,"warning","BI_NATIVE",f)
            end)
        end)
    end)
end
function Reporting.menu_enter(view)
    if view then view._bi_wallet_refresh={seen=wallet_generation-1,retry=0} end
end
function Reporting.menu_exit(view)
    if view then view._bi_wallet_refresh=nil end
end
function Reporting.update_menu_wallet(mod,view,dt)
    pcall(function()
        if not view then return end
        local wallet=view._wallet_element
        if not wallet or wallet._destroyed or type(wallet.update_wallets)~="function" then return end
        if not view._bi_wallet_refresh then Reporting.menu_enter(view) end
        local s=view._bi_wallet_refresh
        if s.promise then
            if s.promise.state=="canceled" then s.promise=nil; s.retry=2 else return end
        end
        if s.seen==wallet_generation then return end
        s.retry=math.max(0,(s.retry or 0)-(tonumber(dt) or 0))
        if s.retry>0 then return end
        -- Only defer this display read, never the existing transaction.
        if type(mutation_pending)=="function" and mutation_pending() then return end
        if wallet._wallet_promise and type(wallet._wallet_promise.is_pending)=="function" and wallet._wallet_promise:is_pending() then return end
        local backend=Managers and Managers.backend
        local store=Managers and Managers.data_service and Managers.data_service.store
        if not backend or not backend:authenticated() or not store then return end
        local generation=wallet_generation
        local ok,promise=pcall(function()
            store:invalidate_wallets_cache()
            return wallet:update_wallets()
        end)
        if not ok or type(promise)~="table" or type(promise.next)~="function" then
            s.retry=2
            emit(mod,"warning","BI_WALLET",{event="REFRESH_FAILED",context="operative_selection",reason=Reporting.error_text(promise)})
            return
        end
        s.promise=promise
        promise:next(function(data)
            pcall(function()
                if view._bi_wallet_refresh~=s or view._wallet_element~=wallet or wallet._destroyed then return end
                s.promise=nil
                if not data or type(data.by_type)~="function" then
                    s.retry=2
                    emit(mod,"warning","BI_WALLET",{event="REFRESH_FAILED",context="operative_selection",reason="native wallet data missing"})
                    return
                end
                s.seen=generation
                local f={event="REFRESHED",context="operative_selection"}
                for _,currency in ipairs(currencies) do
                    local row=data:by_type(currency)
                    f[currency]=member(member(row,"balance"),"amount") or "UNKNOWN"
                end
                emit(mod,"info","BI_WALLET",f)
            end)
        end,function(err)
            pcall(function()
                if view._bi_wallet_refresh~=s then return end
                s.promise=nil; s.retry=2
                emit(mod,"warning","BI_WALLET",{event="REFRESH_FAILED",context="operative_selection",reason=Reporting.error_text(err)})
            end)
        end)
    end)
end
return Reporting
