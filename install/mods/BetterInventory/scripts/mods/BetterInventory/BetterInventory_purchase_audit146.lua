-- HOTFIX146: event-driven purchase audit; no POST, cache mutation or native hook.
-- The caller logs immediately around its EXISTING, serialized purchase Promise.
local Audit = {}
-- Shared within the BetterInventory mod instance across its purchase entry points.
-- Never persist this counter across sessions, as it is only a local correlation.
local count = 0
local function printable(v)
    if v == nil or type(v) == 'table' or type(v) == 'function' or type(v) == 'userdata' then return 'UNKNOWN' end
    local value = tostring(v):gsub('[\r\n\t= ]','_')
    return #value > 100 and value:sub(1,100) or value
end
local function valid_number(value)
    value=tonumber(value)
    return value and value==value and value~=math.huge and value~=-math.huge and value or nil
end
local days = {31,28,31,30,31,30,31,31,30,31,30,31}
local shift = {0,3,2,5,0,3,5,1,4,6,2,4}
local function sunday_last(y,m)
    local last=days[m]
    if m==2 and y%4==0 and (y%100~=0 or y%400==0) then last=29 end
    local yr=y
    if m<3 then yr=yr-1 end
    local weekday=(yr+math.floor(yr/4)-math.floor(yr/100)+math.floor(yr/400)+shift[m]+last)%7
    return last-weekday
end
local function poland_offset(utc)
    local m,d,h=utc.month,utc.day,utc.hour
    if m>=4 and m<=9 then return 2 end
    if m<=2 or m>=11 then return 1 end
    if m==3 then
        local last=sunday_last(utc.year,3)
        return (d>last or (d==last and h>=1)) and 2 or 1
    end
    local last=sunday_last(utc.year,10)
    return (d<last or (d==last and h<1)) and 2 or 1
end
local function clocks()
    if not os or type(os.time)~='function' or type(os.date)~='function' then return nil,nil end
    local ok,t=pcall(os.time)
    if not ok or type(t)~='number' then return nil,nil end
    local valid,u=pcall(os.date,'!*t',t)
    if not valid or type(u)~='table' then return nil,nil end
    local offset=poland_offset(u)
    local x,uval=pcall(os.date,'!%Y-%m-%dT%H:%M:%S',t)
    local y,pval=pcall(os.date,'!%Y-%m-%dT%H:%M:%S',t+3600*offset)
    return x and uval..'Z' or nil,y and pval..(offset==2 and '+02:00' or '+01:00') or nil
end
local function item_gear_id(result)
    local items=type(result)=='table' and result.items
    if type(items)=='table' and #items==1 then
        local one=items[1]
        if type(one)=='table' then return one.gear_id or one.gearId or one.uuid end
    end
end
local function log(mod, values)
    if not mod or type(mod.info)~='function' then return end
    local parts={}
    for _,row in ipairs(values) do parts[#parts+1]=row[1]..'='..printable(row[2]) end
    pcall(mod.info,mod,'%s','[BetterInventory][PurchaseAudit146] '..table.concat(parts,' '))
end
local function fields(event,candidate,policy,source,before,after,status,result,correlation)
    candidate=type(candidate)=='table' and candidate or {}
    local utc,poland=clocks()
    local is_curio=candidate.kind=='curio' or candidate.item_type=='GADGET'
    local item_name=candidate.weapon_name or candidate.item_name
        or candidate.store_item and (candidate.store_item.name or candidate.store_item.display_name)
        or (is_curio and candidate.primary_trait or nil)
    local item_template=candidate.weapon_template or (is_curio and candidate.curio_master_id or nil)
    local weapon_template=is_curio and 'N/A_CURIO' or candidate.weapon_template
    local weapon_family=is_curio and 'N/A_CURIO' or (candidate.weapon_family or candidate.parent_pattern)
    local visual_variant=candidate.curio_variant_id
    if not is_curio and candidate.weapon_template then visual_variant='N/A_WEAPON_EXACT_MK' end
    local character=candidate.character_name or candidate.character_nickname
    local cls=candidate.class_name or candidate.character_class
    local label=character and cls and (tostring(character)..'('..tostring(cls)..')') or nil
    local quoted=valid_number(candidate.price or candidate.price_amount)
    local prior=valid_number(before)
    local post=valid_number(after)
    local delta=prior and post and (prior-post) or nil
    local confirmed=status=='BACKEND_PROMISE_RESOLVED' and quoted and delta==quoted and quoted or nil
    return {
        {'EVENT',event},{'TIMESTAMP_UTC',utc},{'TIMESTAMP_POLAND',poland},
        {'TRANSACTION_ID',type(result)=='table' and (result.transaction_id or result.transactionId) or nil},
        {'LOCAL_CORRELATION',correlation},{'PURCHASE_SOURCE',source},
        {'STORE_NAME',candidate.store_catalogue or candidate.store_kind},
        {'CHARACTER_ID',candidate.character_id}, {'CHARACTER_NICKNAME',character},
        {'CHARACTER_CLASS',cls}, {'CHARACTER_LEVEL',candidate.profile and candidate.profile.current_level},
        {'CHARACTER_LABEL',label},{'ITEM_NAME',item_name},
        {'ITEM_TYPE',candidate.kind or candidate.item_type},{'ITEM_TEMPLATE',item_template},
        {'WEAPON_TEMPLATE',weapon_template},{'WEAPON_FAMILY',weapon_family},
        {'VISUAL_VARIANT',visual_variant},
        {'POWER',candidate.item_level or candidate.power},
        {'RARITY',candidate.rarity},{'RARITY_NAME',candidate.rarity_name},
        {'OFFER_ID',candidate.offer_id or candidate.offerId},
        {'GEAR_ID',item_gear_id(result) or candidate.gear_id},
        {'CURRENCY',candidate.currency or candidate.price_type},
        {'PRICE_QUOTED',quoted},{'PRICE_CONFIRMED',confirmed},
        {'WALLET_BEFORE',prior},{'WALLET_AFTER',post},{'WALLET_DELTA',delta},
        {'WALLET_PROVENANCE',post and 'NATIVE_CACHE_NOT_AUTHORITATIVE_READBACK' or 'UNKNOWN'},
        {'PURCHASE_REASON',candidate.acquisition_reason or candidate.purchase_reason},
        {'RESERVE_POLICY',policy},{'BACKEND_STATUS',status},
        {'ITEM_READBACK_STATUS',item_gear_id(result) and 'RESPONSE_ONLY_UNVERIFIED_GEAR'
            or 'NOT_OBSERVED'},
    }
end
function Audit.begin(mod,candidate,policy,source,before)
    local next_count = count + 1
    if type(mod)=='table' then
        next_count=(tonumber(mod._purchase_audit146_count) or 0)+1
        mod._purchase_audit146_count=next_count
    end
    count=next_count
    local correlation='BI146-'..tostring(count)
    log(mod,fields('SPEND_PREFLIGHT',candidate,policy,source,before,nil,'PREFLIGHT_CHECKED',nil,correlation))
    return {id=correlation,candidate=candidate,policy=policy,source=source,before=before}
end
-- Local preparation is not a backend response or a native rejection.
function Audit.local_result105(mod,tx,status,reason)
    if type(tx)~='table' then return end
    log(mod,{{'EVENT','LOCAL_PURCHASE_RESULT'},{'LOCAL_CORRELATION',tx.id},
        {'OFFER_ID',tx.candidate and tx.candidate.offer_id},{'NATIVE_ENTRY','NO'},
        {'LOCAL_STATUS',status},{'REASON',reason}})
end
function Audit.finish(mod,tx,result,after,status)
    if type(tx)~='table' then return end
    log(mod,fields('BACKEND_RESPONSE',tx.candidate,tx.policy,tx.source,
        tx.before,after,status or 'BACKEND_UNKNOWN',result,tx.id))
end
function Audit.readback(mod,tx,result,verified,reason)
    if type(tx)~="table" then return end
    local ids=type(result)=="table" and result.items or nil
    log(mod,{
        {'EVENT','GEAR_READBACK'}, {'LOCAL_CORRELATION',tx.id},
        {'OFFER_ID',tx.candidate and tx.candidate.offer_id},
        {'CHARACTER_ID',tx.candidate and tx.candidate.character_id},
        {'ITEM_READBACK_STATUS',verified==true and 'GEARSERVICE_CONFIRMED' or 'UNCONFIRMED'},
        {'BACKEND_STATUS',verified==true and 'ACK_GEAR_SETTLED' or 'ACK_GEAR_PENDING'},
        {'REASON',reason}, {'ITEM_COUNT',type(ids)=='table' and #ids or nil},
        {'GEAR_ID',item_gear_id(result)}, {'ITEM_NAME',tx.candidate and (tx.candidate.weapon_name or tx.candidate.primary_trait)},
        {'ITEM_TEMPLATE',tx.candidate and (tx.candidate.weapon_template or tx.candidate.curio_master_id)},
        {'POWER',tx.candidate and tx.candidate.item_level}, {'RARITY',tx.candidate and tx.candidate.rarity},
        {'CURRENCY',tx.candidate and tx.candidate.currency}, {'PRICE_QUOTED',tx.candidate and tx.candidate.price},
    })
end
function Audit._test() return {sunday_last=sunday_last,poland_offset=poland_offset,printable=printable} end
return Audit
