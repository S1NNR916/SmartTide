-- HOTFIX117: H40 2+2 account inventory lane; store-stage only (never per-frame).
-- Each physical gear UUID is processed once. Unknown identity/catalog/cost/mastery
-- or ambiguous backend confirmation STOP that action; never guess or retry POST.
local Promise = require('scripts/foundation/utilities/promise')
local Mastery = require('scripts/utilities/mastery')
local MasterItems = require('scripts/backend/master_items')
local CraftingSettings = require('scripts/settings/item/crafting_settings')
local host = get_mod('BetterInventory')
local root = 'BetterInventory/scripts/mods/BetterInventory/'
local Policy = host:io_dofile(root .. 'BetterInventory_h40_policy117')
local Profiles = host:io_dofile(root .. 'BetterInventory_h40_profiles117')
local ReplacementPolicy = host:io_dofile(root .. 'BetterInventory_godroll_replacement_policy')
local Backend = host:io_dofile(root .. 'auto_crafter/darktide/backend')
local Resolver = host:io_dofile(root .. 'auto_crafter/games_lantern/resolver')
local MasteryPolicy = host:io_dofile(root .. 'auto_crafter/core/mastery_policy')
local BlessingKeys128 = host:io_dofile(root .. 'BetterInventory_h40_blessing_keys128')
local Memory57 = host:io_dofile(root .. 'BetterInventory_memory_budget57')
local Lane = {}

-- NEXT31: the result of inspecting gear is not necessarily a pending native
-- transaction. Keep the phase dependency explicit so a sub-400 item cannot
-- starve the separate Mastery owner. Uncertain writes always remain blocking.
function Lane.classify_status31(status, entry)
    if status=='done' or status=='written' or status=='already_done' then return 'COMPLETED' end
    if status=='already_correct' then return 'ALREADY_CORRECT' end
    if status=='below_400' or status=='disappeared' or status=='not_strict_godroll' or status=='surplus_canonical46'
        or status=='no_safe_2plus2:no_h40_profile'
        or status=='no_safe_2plus2:H40_DAUNTLESS_PROFILE_PROVISIONAL'
        or status=='no_safe_2plus2:H40_HIVE_SCUM_PROFILE_PROVISIONAL' then return 'NOT_APPLICABLE' end
    if status=='native_slots_missing' then
        local item=entry and entry.item
        if item and tonumber(item.rarity) and tonumber(item.rarity)<5
            and type(item.perks)=='table' and type(item.traits)=='table' then
            return 'NOT_ACTIONABLE_THIS_PHASE'
        end
        return 'MISSING_REQUIRED_DATA'
    end
    if status=='waiting_for_mastery' or status=='reserve' or status=='insufficient_resources'
        or status=='locked:perk_mastery_locked'
        or status=='locked:blessing_not_unlocked' then return 'NOT_ACTIONABLE_THIS_PHASE' end
    if status=='invalid:native_item_ineligible' or status=='invalid:native_crafting_rejected' then return 'NOT_APPLICABLE' end
    if status=='pass_limit' then return 'ACTIONABLE_PENDING' end
    if status=='manual_change_frozen' or status=='target_changed_protect_old_item' then return 'PROTECTED' end
    if status=='write_unconfirmed' or status=='ambiguous_post_result' or status=='record_blocked' or status=='uncertain_native_intent'
        or status=='physical_identity_changed' or status=='mark_changed_reverse_pending'
        or status=='ledger_not_persisted' or status=='unexpected_record_state' or status=='keeper_intent_pending79' then
        return 'UNCERTAIN_TRANSACTION'
    end
    if status=='context_changed' then return 'FAILED' end
    if status=='unexpected_error' then return 'RETRYABLE_ERROR' end
    return 'MISSING_REQUIRED_DATA'
end

function Lane.record_status31(counts,status,entry)
    local kind=Lane.classify_status31(status,entry)
    local fields={COMPLETED='completed_count',ALREADY_CORRECT='completed_count',
        NOT_APPLICABLE='not_applicable_count',NOT_ACTIONABLE_THIS_PHASE='not_actionable_count',
        ACTIONABLE_PENDING='actionable_pending_count',WAITING_FOR_NATIVE_ACK='waiting_native_ack_count',
        UNCERTAIN_TRANSACTION='uncertain_transaction_count',RETRYABLE_ERROR='retryable_error_count',
        MISSING_REQUIRED_DATA='missing_required_data_count',PROTECTED='protected_count',FAILED='failed_count'}
    local field=fields[kind]
    counts[field]=(counts[field] or 0)+1
    local blocking=kind=='ACTIONABLE_PENDING' or kind=='WAITING_FOR_NATIVE_ACK'
        or kind=='UNCERTAIN_TRANSACTION' or kind=='RETRYABLE_ERROR'
        or kind=='MISSING_REQUIRED_DATA' or kind=='FAILED'
    if blocking then
        counts.blocking_count=counts.blocking_count+1
        counts.deferred=counts.deferred+1
    end
    local row={gear_id=tostring(entry.gear_id),character=tostring(entry.character_id),
        power=entry.power,rarity=entry.rarity,exact_mk=entry.template,
        godroll_status=entry.strict_godroll==true and 'STRICT_GODROLL'
            or entry.verdict_verified==true and 'VERIFIED_OTHER' or 'UNKNOWN',
        checkpoint_status=kind,checkpoint_reason=status,pending_owner=blocking and 'H40' or 'NONE',
        safe_next_action=blocking and 'READ_AND_RECONCILE' or 'CONTINUE_INDEPENDENT_PHASE'}
    counts.item_results[#counts.item_results+1]=row
    return kind,blocking
end

local Reserve124 = host:io_dofile(root .. 'BetterInventory_resource_reserve124')
local FLOOR_TRAITS = Reserve124.floor()
local FLOOR_MASTERY = Reserve124.floor('RESERVE_MASTERY_POWER_CAP')
local LEDGER_KEY = '_hf117_h40_physical_weapon_ledger_v1'
local MAX_TRAIT_POSTS = 20
local MAX_MASTERY_WRITES = 64
local MAX_ITEMS_PER_PASS = 96
local function finite(n)
    n=tonumber(n)
    return n and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local function canonical(name)
    local val=type(name)=='table' and name.name or name
    val=type(val)=='string' and val:lower() or ''
    if val=='adamant' then return 'arbites' end
    if val=='cryptic' then return 'skitarii' end
    if val=='broker' then return 'hive-scum' end
    return val
end
local function account_id()
    local save=Managers and Managers.save
    if not save or type(save.save_data_account_id)~='function' then return nil end
    local ok,value=pcall(save.save_data_account_id,save)
    return ok and value~=nil and tostring(value) or nil
end
local function log(mod, message)
    if type(mod.info)=='function' then pcall(mod.info,mod,'%s','[H40Craft117] '..tostring(message)) end
end
local function current_mark(item)
    return item and item.weapon_template or nil
end
local function read_book_status(catalog,id,tier)
    for _, entry in ipairs(catalog and catalog.blessings or {}) do
        if entry.id==id then
            for _, row in ipairs(entry.tiers or {}) do
                if tonumber(row.tier)==tonumber(tier) then return row.status end
            end
        end
    end
    return nil
end
local function known_perk_rank(mastery)
    if type(Mastery.get_max_perk_rarity_unlocked_level)~='function' then return nil end
    local ok,v=pcall(Mastery.get_max_perk_rarity_unlocked_level,mastery)
    return ok and finite(v) or nil
end
-- OFFLINE43: static unlock/pattern evidence is not backend item authority.
-- This read-only resolver is used by the existing catalogue lane; it never
-- returns a 2+2 mutation target, even when the exact Mk is known.
local function provisional_reason45(plan)
    return plan.native_class45=='broker' and 'H40_HIVE_SCUM_PROFILE_PROVISIONAL' or 'H40_DAUNTLESS_PROFILE_PROVISIONAL'
end
local function native_profile43(entry,plan)
    local item=entry and entry.item
    if not plan or plan.read_only43~=true or type(item)~='table' then return nil,'PROFILE_UNKNOWN' end
    local required=plan.native_class45 or 'dauntless'
    local prefix=required=='broker' and 'HIVE_SCUM' or 'DAUNTLESS'
    if canonical(entry.archetype)~=canonical(required) or entry.template~=plan.native_master43:match('([^/]+)$')
        or item.name~=plan.native_master43 or item.weapon_template~=entry.template
        or item.item_type~=(plan.native_kind43=='melee' and 'WEAPON_MELEE' or 'WEAPON_RANGED')
        or type(item.parent_pattern)~='string' or item.parent_pattern=='' then return nil,prefix..'_NATIVE_IDENTITY_UNKNOWN' end
    if type(MasterItems.get_item)~='function' then return nil,prefix..'_MASTER_UNAVAILABLE' end
    local ok,master=pcall(MasterItems.get_item,item.name)
    if not ok or type(master)~='table' or master.name~=item.name
        or master.weapon_template~=entry.template or master.parent_pattern~=item.parent_pattern
        or master.item_type~=item.item_type then return nil,prefix..'_MASTER_IDENTITY_UNKNOWN' end
    local classes=master.archetypes
    if type(classes)~='table' then return nil,prefix..'_MASTER_ARCHETYPES_UNKNOWN' end
    local count=0;local allowed=false
    for k,v in pairs(classes) do
        if type(k)~='number' or k<1 or k%1~=0 or type(v)~='string' then return nil,prefix..'_MASTER_ARCHETYPES_UNKNOWN' end
        count=count+1;if v==required then allowed=true end
    end
    if count~=#classes then return nil,prefix..'_MASTER_ARCHETYPES_UNKNOWN' end
    if (count>0 or required=='broker') and not allowed then return nil,prefix..'_MASTER_ARCHETYPE_REJECTED' end
    return {mark=entry.template,master=item.name,native_pattern=plan.native_pattern43,
        parent_pattern=item.parent_pattern,stat_keys=plan.stat_keys43,preferred_dump_key=plan.preferred_dump_key43,
        dump_basis=plan.dump_basis43,blessing_templates=plan.native_blessing_templates43,
        perk_templates=plan.native_perk_templates43,status='READ_ONLY_NATIVE_APPLICABILITY',
        live_trait_eligibility='UNVERIFIED',approved_2plus2=false},provisional_reason45(plan)
end
Lane.native_profile43=native_profile43
local function resolve_targets(entry,catalog)
    local archetype=canonical(entry.archetype)
    local per_class=Profiles.by_class and Profiles.by_class[archetype]
    local plan=per_class and per_class[entry.template]
    if plan and plan.read_only43 then return nil,provisional_reason45(plan) end
    if not plan or type(plan.perks)~='table' or type(plan.blessings)~='table' then
        return nil,'no_h40_profile'
    end
    if type(Resolver._test)~='table' or type(Resolver._test.resolve_traits)~='function' then
        return nil,'resolver_unavailable'
    end
    local function locale(key)
        if type(Localize)~='function' then return '' end
        local ok,v=pcall(Localize,key)
        return ok and type(v)=='string' and v or ''
    end
    local perks,pr=Resolver._test.resolve_traits({{label=plan.perks[1]},{label=plan.perks[2]}},catalog.perks,'perk',locale,entry.item.item_type=='WEAPON_MELEE' and 'melee' or 'ranged')
    if not perks then return nil,'perk_'..tostring(pr) end
    -- HOTFIX128: H40 target identity is language-independent.
    -- Only exact native localization keys in the live sticker book qualify.
    local blessings,br=BlessingKeys128.resolve(plan.blessings,catalog.blessings)
    if not blessings or #blessings~=2 then return nil,'blessing_'..tostring(br or 'not_in_native_book') end
    for _,group in ipairs({perks,blessings}) do
        if #group~=2 or group[1].id==group[2].id then return nil,'invalid_2plus2' end
        for _, t in ipairs(group) do
            if type(t.id)~='string' or not finite(t.rarity) or t.rarity~=4 then
                return nil,'invalid_live_trait_target'
            end
        end
    end
    return {perks=perks,traits=blessings},nil
end

-- NEXT47: this is a read-only catalogue lane, independent of paid H40.
-- Owner, native pattern and exact destination Mk are part of the key.
local function catalogue_identity53(mod)
    local manager=Managers and Managers.backend
    local services=Managers and Managers.data_service
    local version
    if type(MasterItems.get_cached_version)=='function' then
        local ok,v=pcall(MasterItems.get_cached_version);if ok then version=v end
    end
    local recipe=manager and manager.interfaces and manager.interfaces.crafting
    local costs
    if recipe and type(recipe.crafting_costs)=='function' then
        local ok,v=pcall(recipe.crafting_costs,recipe);if ok then costs=v end
    end
    return version,costs,manager,services and services.crafting,services and services.mastery,mod._bi_catalog_epoch53
end

-- A second H40 discovery path used to overwrite these rows without a clock
-- witness, rendering the just-discovered targets permanently UNKNOWN.
local function material_cache55(mod,account)
    local version,costs,manager,crafting,mastery,epoch=catalogue_identity53(mod)
    local cache=mod._bi_material_targets47
    if type(cache)~='table' or cache.schema57~=1 or cache.account~=account or cache.master_version53~=version
        or cache.costs53~=costs or cache.manager53~=manager or cache.crafting53~=crafting
        or cache.mastery53~=mastery or cache.epoch53~=epoch then
        cache={schema57=1,serial57=0,account=account,targets={},shared57={},master_version53=version,costs53=costs,
            manager53=manager,crafting53=crafting,mastery53=mastery,epoch53=epoch}
        mod._bi_material_targets47=cache
    end
    mod._bi_material_profiles46=Profiles.by_class
    return cache,version,costs,manager,crafting,mastery,epoch
end
local function read_clock55()
    local tm=Managers and Managers.time
    if tm and type(tm.time)=='function' then
        local ok,t=pcall(tm.time,tm,'main')
        if ok and type(t)=='number' and t==t and t>=0 and t<math.huge then return t end
    end
end
local function shared_key57(class,pattern,mk,master)
    return class..'\0'..pattern..'\0'..mk..'\0'..master
end
local function fresh57(row,stamp,master,signature,ttl)
    return stamp and row and row.master52==master and row.signature==signature and row.targets
        and type(row.read_at48)=='number' and stamp>=row.read_at48 and stamp-row.read_at48<=ttl
end
-- Deterministic bounded storage; no live item, promise, or arbitrary callback.
-- Eviction only produces UNKNOWN, never permission to retire a weapon.
local function put57(cache,ownerkey,sharedkey,row)
    -- All inserts pass here; external invalidations only remove rows. A
    -- conservative cached count avoids walking the entire map on every insert.
    -- Recount before eviction so removals never evict a still-needed entry.
    cache.counts75=cache.counts75 or {}
    local function bounded(name,map,key,value,cap)
        if map[key]==nil then
            local count=cache.counts75[name]
            if not count or count>=cap then
                local oldest,at
                count=0
                for k,r in pairs(map) do
                    count=count+1
                    local stamp=type(r)=='table' and r.read_at48 or 0
                    stamp=type(stamp)=='number' and stamp or 0
                    if not at or stamp<at or stamp==at and k<oldest then oldest,at=k,stamp end
                end
                if count>=cap and oldest then map[oldest]=nil;count=count-1 end
            end
            cache.counts75[name]=count+1
        end
        map[key]=value
    end
    bounded('shared',cache.shared57,sharedkey,row,1024)
    if ownerkey then bounded('owner',cache.targets,ownerkey,row,4096) end
end
local function compact_targets57(targets)
    local result={perks={},traits={}}
    for _,group in ipairs({'perks','traits'}) do
        for i,row in ipairs(targets[group]) do result[group][i]={id=row.id,rarity=row.rarity} end
    end
    return result
end
function Lane.store_material_targets55(mod,entry,catalog,current,witness,stamp,serial)
    local account=account_id()
    if not account or not current() or type(entry)~='table' or type(entry.item)~='table'
        or type(catalog)~='table' or catalog.available~=true or catalog.parent_pattern~=entry.item.parent_pattern
        or catalog.item_name~=entry.item.name then return false,'CATALOG_IDENTITY_UNKNOWN' end
    local class=canonical(entry.archetype);local mk=entry.template or entry.weapon_template or entry.item.weapon_template
    local targets,reason=resolve_targets({archetype=class,template=mk,item=entry.item},catalog)
    if not targets or not stamp then return false,reason or 'CLOCK_UNKNOWN' end
    local profile=Profiles.by_class[class] and Profiles.by_class[class][mk]
    if not profile or not entry.character_id or type(entry.item.parent_pattern)~='string' then return false,'TARGET_IDENTITY_UNKNOWN' end
    local cache=material_cache55(mod,account)
    if cache~=witness or serial~=nil and serial~=cache.serial57 or not read_clock55() or read_clock55()<stamp or read_clock55()-stamp>300 then return false,'CATALOG_WITNESS_STALE' end
    if cache.inflight48 then return false,'CATALOG_BATCH_INFLIGHT' end
    local pattern=entry.item.parent_pattern
    local row={signature=table.concat(profile.perks,'\0')..'|'..table.concat(profile.blessings,'\0'),
        targets=compact_targets57(targets),read_at48=stamp,master52=entry.item.name,pattern57=pattern}
    put57(cache,tostring(entry.character_id)..'@'..class..'@'..pattern..'@'..mk,shared_key57(class,pattern,mk,entry.item.name),row)
    return true
end
function Lane.retire_material_read89(mod)
    local batch=Lane.active_material89
    if not batch or batch.mod~=mod or not batch.retire89 then return false end
    local ok,valid=pcall(batch.valid89)
    if ok and valid then return false end
    batch.retire89()
    return true
end
function Lane.prepare_material_targets47(mod, entries, current, masteries, finish_offer_batch)
    local account=account_id()
    if not account or type(entries)~='table' or not current() then return Promise.resolved(false) end
    local cache,version,costs,manager,crafting,mastery,epoch=material_cache55(mod,account)
    local read_clock48=read_clock55
    local serial57=cache.serial57
    Lane.retire_material_read89(mod)
    if cache.inflight48 or Lane.active_material89 then return Promise.resolved(false) end
    if not Memory57.admit(mod) then
        mod._bi_material_discovery53={pressure_paused57=true}
        return Promise.resolved(false)
    end
    local batch75={mod=mod}
    local function valid()
        if cache.inflight48~=batch75 or Lane.active_material89~=batch75 or not current()
            or not mod.background_ready75(true) or account_id()~=account or mod._bi_material_targets47~=cache or cache.serial57~=serial57 then return false end
        local v,c,m,cs,ms,e=catalogue_identity53(mod)
        return v==version and c==costs and m==manager and cs==crafting and ms==mastery and e==epoch
    end
    local cleanup75
    cache.inflight48=batch75;Lane.active_material89=batch75
    local function clear75()
        if cache.inflight48==batch75 then cache.inflight48=nil end
        if Lane.active_material89==batch75 then Lane.active_material89=nil end
        batch75.retire89=nil;batch75.valid89=nil;batch75.mod=nil
    end
    batch75.valid89=valid
    batch75.retire89=function()
        if cleanup75 then cleanup75(false) else clear75() end
    end
    local kind75=finish_offer_batch and "shop" or "owned"
    local function process75(work)
        return mod.background_process75(kind75,valid,work,true)
    end
    return process75(function(tick75)
    if not valid() then clear75();return false end
    local now48=read_clock48()
    local seen,work,conflicts={},{},{}
    local signatures75={}
    local function signature75(plan)
        local value=signatures75[plan]
        if not value then value=table.concat(plan.perks or {},"\0").."|"..table.concat(plan.blessings or {},"\0");signatures75[plan]=value end
        return value
    end
    local stats={requested=0,unknown=0,failed=0,cache_hits=0,shared_hits57=0,reason_counts={},retries58=0,details58={},dauntless43={},hive_scum45={}}
    mod._bi_material_discovery53=stats
    local function unknown(reason)
        stats.unknown=stats.unknown+1
        stats.reason_counts[reason]=(stats.reason_counts[reason] or 0)+1
    end
    local function detail58(reason,owner,class,mk,item,err)
        if #stats.details58>=30 then return end
        local function field(v) return (type(v)=='string' or type(v)=='number') and tostring(v):gsub('[%c%s=]','_'):sub(1,200) or 'UNKNOWN' end
        local row=string.format('CATALOG58 reason=%s owner=%s class=%s mk=%s master=%s pattern=%s native_error=%s',
            field(reason),field(owner),field(class),field(mk),field(item and item.name),field(item and item.parent_pattern),field(err))
        stats.details58[#stats.details58+1]=row;log(mod,row)
    end
    for _,entry in ipairs(entries) do
        tick75()
        local item=entry.item
        local a=canonical(entry.archetype);local mk=entry.template or entry.weapon_template or item and item.weapon_template
        local owner=entry.character_id and tostring(entry.character_id)
        local profile=Profiles.by_class[a] and Profiles.by_class[a][mk]
        if owner and profile and profile.read_only43 then
            local observed,why=native_profile43({archetype=a,template=mk,item=item},profile)
            if valid() then
                local exact_item=type(item)=='table' and item or nil
                local key=mk..'@'..tostring(exact_item and exact_item.name)
                local observations=profile.native_class45=='broker' and stats.hive_scum45 or stats.dauntless43
                if not observations[key] then
                    -- At most one observation per exact native mark/identity in this batch.
                    local n=0;for _ in pairs(observations) do n=n+1 end
                    if n<(profile.native_class45=='broker' and 1 or 47) then observations[key]=observed or {mark=mk,status=why} end
                    detail58(why,owner,a,mk,exact_item)
                end
                unknown(why)
            end
        elseif owner and profile and item and type(item.name)=='string' and type(item.parent_pattern)=='string' then
            local key=owner..'@'..a..'@'..item.parent_pattern..'@'..mk
            if not seen[key] then
                seen[key]=item.name
                local signature=signature75(profile)
                local prior=cache.targets[key]
                local sharedkey=shared_key57(a,item.parent_pattern,mk,item.name)
                local ttl=manager~=nil and 300 or 60
                -- Offer batches still require fresh native evidence. For owned
                -- planning, an exact identity already observed for this account
                -- and class can be bound to another observed physical owner.
                if not finish_offer_batch and fresh57(prior,now48,item.name,signature,ttl) then stats.cache_hits=stats.cache_hits+1
                elseif not finish_offer_batch and fresh57(cache.shared57[sharedkey],now48,item.name,signature,ttl) then
                    put57(cache,key,sharedkey,cache.shared57[sharedkey]);stats.cache_hits=stats.cache_hits+1;stats.shared_hits57=stats.shared_hits57+1
                else
                    local identity={name=item.name,parent_pattern=item.parent_pattern,item_type=item.item_type}
                    work[#work+1]={key=key,sharedkey=sharedkey,
                        entry={archetype=a,template=mk,item=identity,character_id=owner},signature=signature}
                end
            elseif seen[key]~=item.name and not conflicts[key] then
                conflicts[key]=true;cache.targets[key]=nil;unknown("MULTIPLE_NATIVE_MASTERS_FOR_TARGET")
            end
        elseif item and (item.item_type=='WEAPON_MELEE' or item.item_type=='WEAPON_RANGED') then
            local why=not owner and 'OWNER_UNKNOWN' or a=='' and 'CLASS_UNKNOWN'
                or type(mk)~='string' and 'EXACT_MK_UNKNOWN' or not profile and 'H40_CLASS_OR_MK_PROFILE_MISSING'
                or type(item.name)~='string' and 'NATIVE_MASTER_ID_UNKNOWN' or 'NATIVE_PATTERN_UNKNOWN'
            unknown(why);detail58(why,owner,a,mk,item)
        end
    end
    mod.background_atomic75(kind75,table.sort,work,function(a,b)return a.key<b.key end)
    local grouped,groups={},{}
    for _,row in ipairs(work) do
        tick75()
        if not conflicts[row.key] then
        local item=row.entry.item
        local key=item.name..'\0'..item.parent_pattern
        local group=grouped[key]
        if not group then group={key=key,master=item.name,pattern=item.parent_pattern,rows={}};grouped[key]=group;groups[#groups+1]=group end
        group.rows[#group.rows+1]=row
        end
    end
    local count=#groups
    if count==0 then local qualified=valid();stats.remaining=0;clear75();return stats.unknown==0 and qualified end
    local backend=Backend.new({})
    local release=Memory57.begin_catalog(mod)
    if not release then stats.remaining=count;clear75();return false end
    local seed=masteries
    if backend.discover_weapon_identity57 then seed=nil end
    local ok,opened=pcall(backend.begin_catalog_read53,backend,valid,seed,function()
        return valid() and Memory57.admit(mod)
    end)
    if not ok or opened~=true then
        clear75()
        release()
        stats.failed=stats.failed+1
        return Promise.resolved(false)
    end
    -- Store discovery has already filtered to the families of real offers.
    -- Finish that finite serial work list instead of repeatedly rescanning the shop.
    -- Owned maintenance keeps bounded batches; rotate by stable key, not the
    -- index of a list whose preceding entries disappear as they become fresh.
    local limit=math.min(count,finish_offer_batch and 192 or 8)
    local start=1
    if count>limit and cache.cursor_key53 then
        for i=1,count do if groups[i].key>cache.cursor_key53 then start=i;break end end
    end
    local settled=false
    local function finish(ok)
        if settled then return false end
        settled=true
        local qualified=ok and valid()
        clear75()
        if backend.end_catalog_read53 then
            local closed,summary=pcall(backend.end_catalog_read53,backend)
            if closed then stats.native_reads=summary else ok=false end
        end
        release()
        stats.remaining=count-(stats.requested or 0)
        local reasons={}
        for reason,n in pairs(stats.reason_counts) do reasons[#reasons+1]=reason..'='..n end
        table.sort(reasons)
        log(mod,string.format('CATALOG57 groups=%d requested=%d hits=%d shared=%d unknown=%d failed=%d remaining=%d native_reads=%s reasons=%s',
            count,stats.requested,stats.cache_hits,stats.shared_hits57,stats.unknown,stats.failed,stats.remaining,tostring(stats.native_reads and stats.native_reads.native or '?'),table.concat(reasons,',')))
        if stats.retries58>0 then log(mod,'CATALOG58 state=READ_RETRY_SUMMARY retries='..stats.retries58..' failed='..stats.failed) end
        return ok and qualified and stats.remaining==0 and stats.unknown==0 and stats.failed==0
    end
    cleanup75=finish
    local function step(offset)
        if offset>=limit or not valid() then return Promise.resolved(finish(offset>=limit)) end
        if not Memory57.admit(mod) then stats.pressure_paused57=true;return Promise.resolved(finish(false)) end
        local group=groups[(start+offset-1)%count+1]
        stats.requested=stats.requested+1
        local function request58()
            local ok,request=pcall(backend.discover_weapon_identity57 or backend.discover_weapon_catalog,backend,{master_id=group.master,parent_pattern=group.pattern},
                backend.discover_weapon_identity57 and process75 or nil)
            if not ok or not request or type(request.next)~='function' then return Promise.rejected('CATALOG_REQUEST_START_FAILED') end
            return request
        end
        return request58():catch(function(err)
            local reason=type(err)=='table' and (err.description or err.message or err.code) or err
            if not valid() then return Promise.rejected(err) end
            if reason=='catalog_optional_pressure57' then return Promise.rejected(err) end
            -- Retry transient read failures only, never missing native identities.
            if type(reason)=='string' and (reason:find('identity',1,true) or reason:find('category',1,true) or reason:find('scope_changed',1,true)) then return Promise.rejected(err) end
            stats.retries58=stats.retries58+1
            return request58()
        end):next(function(catalog)
            return process75(function(tick)
                if not valid() then return false end
                local available=catalog and catalog.available==true and catalog.parent_pattern==group.pattern and catalog.item_name==group.master
                local stamp=read_clock48()
                local resolved75,pending75={},{}
                local function resolved(entry,key,signature)
                    local prior=resolved75[key]
                    if prior and prior.signature==signature then return prior.record,prior.reason end
                    local targets,reason
                    if available then targets,reason=resolve_targets(entry,catalog) end
                    local record=targets and stamp and {signature=signature,targets=compact_targets57(targets),read_at48=stamp,
                        master52=group.master,pattern57=group.pattern} or nil
                    resolved75[key]={signature=signature,record=record,reason=reason}
                    return record,reason
                end
                for _,row in ipairs(group.rows) do
                    tick()
                    local record,reason=resolved(row.entry,row.sharedkey,row.signature)
                    pending75[#pending75+1]={owner=row.key,shared=row.sharedkey,record=record}
                    if not record then
                        local why=reason or (not stamp and 'CLOCK_UNKNOWN' or 'NATIVE_CATALOG_UNKNOWN')
                        unknown(why);detail58(why,row.entry.character_id,row.entry.archetype,row.entry.template,row.entry.item)
                    end
                end
                -- The catalogue metadata is shared; owner binding is still
                -- derived only from an exact observed physical item.
                if available and stamp and group.rows[1] then
                    local e=group.rows[1].entry
                    for class,plans in pairs(Profiles.by_class) do
                        tick()
                        local plan=plans[e.template]
                        if plan and not plan.read_only43 and type(plan.perks)=='table' and type(plan.blessings)=='table' then
                            local key=shared_key57(class,group.pattern,e.template,group.master)
                            local sig=signature75(plan)
                            if not fresh57(cache.shared57[key],stamp,group.master,sig,300) then
                                local record=resolved({archetype=class,template=e.template,item=e.item},key,sig)
                                if record then pending75[#pending75+1]={shared=key,record=record} end
                            end
                        end
                    end
                end
                -- Publish only a fully processed, still-current native group.
                -- The group contains one master/pattern, one row per owner/Mk.
                if not valid() then return false end
                mod.background_atomic75(kind75,function()
                    for _,row in ipairs(pending75) do
                        if row.record then put57(cache,row.owner,row.shared,row.record)
                        else cache.targets[row.owner]=nil;cache.shared57[row.shared]=nil end
                    end
                end)
                return available==true
            end)
        end):catch(function(err)
            local native_error=type(err)=='table' and (err.description or err.message or err.code) or err
            if native_error=='catalog_optional_pressure57' then
                stats.pressure_paused57=true
                stats.requested=stats.requested-1
                return false
            end
            stats.failed=stats.failed+1
            local reason=valid() and 'CATALOG_READ_FAILED' or 'CATALOG_CONTEXT_CHANGED'
            for _,row in ipairs(group.rows) do
                -- A cancelled request is not negative evidence about a shared row.
                if valid() then cache.targets[row.key]=nil;cache.shared57[row.sharedkey]=nil end
                unknown(reason);detail58(reason,row.entry.character_id,row.entry.archetype,row.entry.template,row.entry.item,native_error)
            end
            return false
        end):next(function()
            if stats.pressure_paused57 or not valid() then return finish(false) end
            cache.cursor_key53=group.key
            if offset+1>=limit then return finish(true) end
            return Promise.delay(.25):next(function() return step(offset+1) end)
        end)
    end
    return step(0):catch(function() finish(false);return false end)
    end):catch(function()
        if cleanup75 then cleanup75(false) else clear75() end
        return false
    end)
end

-- HOTFIX125: Mastery allocation must not depend on perk resolution,
-- rarity >= 400, two equipped slots, or a successful 2+2 crafting profile.
-- Unknown named blessing in an otherwise configured profile fails closed:
-- we may not spend the account's points on arbitrary filler first.
local function resolve_blessing_targets(entry,catalog)
    local archetype=canonical(entry and entry.archetype)
    local by_class=Profiles.by_class and Profiles.by_class[archetype]
    local profile=by_class and by_class[entry and entry.template]
    if not profile then return {traits={}},'no_candidate_profile' end
    if profile.read_only43 then return {traits={}},provisional_reason45(profile) end
    if type(profile.blessings)~='table' or #profile.blessings~=2 then
        return {traits={}},'profile_blessings_invalid'
    end
    local known,reason=BlessingKeys128.resolve(profile.blessings,catalog and catalog.blessings)
    if not known then return {traits={}},reason or 'native_identity_unavailable' end
    -- If one profile blessing does not exist in the verified native book,
    -- prioritize the other one and log the missing identity. Do not invent
    -- a match or depend on Polish/English Localize() strings.
    return {traits=known},reason
end

local function provisional_profile43(entry)
    local by_class=Profiles.by_class and Profiles.by_class[canonical(entry and entry.archetype)]
    local profile=by_class and by_class[entry and entry.template]
    return profile and profile.read_only43==true or false, profile and profile.read_only43 and provisional_reason45(profile) or nil
end

function Lane.trait_only_hold59(entry)
    local by_class=Profiles.by_class and Profiles.by_class[canonical(entry and entry.archetype)]
    local profile=by_class and by_class[entry and entry.template]
    if not profile or profile.read_only43~=true then return false end
    local native=native_profile43(entry,profile)
    return native~=nil
end

local function has_blessing_profile(entry)
    local by_class=Profiles.by_class and Profiles.by_class[canonical(entry and entry.archetype)]
    local profile=by_class and by_class[entry and entry.template]
    return profile and not profile.read_only43 and type(profile.blessings)=="table" and #profile.blessings==2 or false
end

-- A provisional physical profile with no configured blessing preferences
-- has no priority to reserve. Explicit but unverified preferences remain held.
local function priority_unverified106(entry)
    local by_class=Profiles.by_class and Profiles.by_class[canonical(entry and entry.archetype)]
    local profile=by_class and by_class[entry and entry.template]
    if not profile or profile.blessings==nil then return false end
    if type(profile.blessings)=='table' and next(profile.blessings)==nil then return false end
    return not has_blessing_profile(entry)
end

-- Only explicit preferences bind points. Native template inventories
-- (including provisional profiles) describe applicability, not preferences.
function Lane.needs_priority107(id)
    local key=type(id)=='string' and id:match('([^/]+)$')
    if not key then return true end
    for _,profiles in pairs(Profiles.by_class or {}) do
        local p=profiles[key]
        if p and p.blessings~=nil and (type(p.blessings)~='table' or next(p.blessings)) then return true end
    end
    return false
end
function Lane.priority107(entry,catalog)
    if entry.priority_unverified106 then return nil,entry.hold107 or 'required_profile_unknown' end
    local result,seen={},{}
    for _,source in ipairs(entry.priorities107 or {}) do
        local profile=Profiles.by_class[canonical(source.archetype)][source.template]
        if not profile or type(profile.blessings)~='table' or #profile.blessings~=2 then
            return nil,'required_pair_invalid'
        end
        local traits,why=BlessingKeys128.resolve(profile.blessings,catalog.blessings)
        if why or not traits or #traits~=2 then return nil,why or 'required_identity_incomplete' end
        for _,target in ipairs(traits) do
            if seen[target.id] and seen[target.id]~=target.rarity then return nil,'family_rank_conflict' end
            if not seen[target.id] then
                seen[target.id]=target.rarity;result[#result+1]=target
            end
        end
    end
    return {traits=result}
end

local function full_target_key(targets)
    if type(targets)~='table' then return '' end
    return Policy.signature(targets.perks)..'#'..Policy.signature(targets.traits)
end

function Lane.is_ready_for_empower(mod,gear_id,current_item)
    local account=account_id()
    local state=mod and mod:get(LEDGER_KEY)
    local book=type(state)=='table' and state[account or '?']
    local record=book and book.items and book.items[tostring(gear_id)]
    if type(record)~='table' or record.blocked
      or not Policy.finished(record) or record.ever_written==nil
      or record.perks.blocked or record.traits.blocked
      or record.perks.inflight or record.traits.inflight then return false end
    if current_item~=nil then
        if type(current_item)~='table'
          or current_mark(current_item)~=record.mark
          or Policy.signature(current_item.perks)~=record.perks.last
          or Policy.signature(current_item.traits)~=record.traits.last then return false end
    end
    return true
end

function Lane.is_mark_locked(mod,gear_id,requested_template)
    local account=account_id()
    local state=mod and mod:get(LEDGER_KEY)
    local book=type(state)=='table' and state[account or '?']
    local entry=book and book.items and book.items[tostring(gear_id)]
    return type(entry)=='table' and (entry.ever_written==true or entry.completed_once==true)
        and type(entry.mark)=='string' and entry.mark~=requested_template
end

-- The existing MK36 intent owns this transition. No second mark POST or
-- speculative trait write is introduced by this witness/commit pair.
local function mark_record65(mod,id)
    local account=account_id();local state=mod:get(LEDGER_KEY)
    if not account or state~=nil and type(state)~='table' then return nil,false end
    local book=state and state[account]
    if book~=nil and (type(book)~='table' or book.version~=1 or type(book.items)~='table') then return nil,false end
    local rec=book and book.items[tostring(id)]
    if rec~=nil and type(rec)~='table' then return nil,false end
    return rec,true,state,book
end
local function mark_persist65(mod,state,book,id,rec)
    local account=account_id()
    if not account or type(state)~='table' or state[account]~=book then return false end
    local updated=table.clone(state);updated[account]=table.clone(book)
    updated[account].items=table.clone(book.items);updated[account].items[tostring(id)]=rec
    local ok,saved=pcall(function()
        if mod:set(LEDGER_KEY,updated,false)==false then return false end
        local dmf=get_mod('DMF')
        if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
        dmf.save_unsaved_settings_to_file()
        return account_id()==account and table.equals(updated,Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY))
    end)
    return ok and saved==true
end
function Lane.prepare_mark65(mod,owner,id,item,source,target,pattern,generation,before_write89)
    local rec,known,state,book=mark_record65(mod,id)
    if not known then return false end
    if not rec then return true,nil end
    if rec.blocked or rec.character_id~=owner or rec.family~=pattern or rec.mark~=source
        or type(item)~='table' or current_mark(item)~=source or item.parent_pattern~=pattern then return false end
    local candidate=table.clone(rec)
    local changed=false
    for _,kind in ipairs({'perks','traits'}) do
        local group=candidate[kind]
        if group~=nil then
            if type(group)~='table' then return false end
            candidate[kind]=table.clone(group)
            local ok,reason=Policy.reconcile_group(candidate,kind,item[kind])
            if not ok then return false end
            if reason=='previous_post_confirmed' then changed=true end
        end
    end
    if changed then
        if before_write89 and not before_write89('H40_PRIOR_READBACK_LOCAL_WRITE89') then return false end
        if not mark_persist65(mod,state,book,id,candidate) then return false end
        rec=candidate
    end
    return true,{schema=1,account=account_id(),owner=owner,gear=tostring(id),family=pattern,source=source,target=target,
        generation=generation,perks=Policy.signature(item.perks),traits=Policy.signature(item.traits),before=table.clone(rec)}
end
function Lane.mark_authorized65(mod,record,id,target)
    local rec,known=mark_record65(mod,id)
    local w=record and record.h40_rebind65
    if not known then return false end
    if not rec then return w==nil end
    return type(w)=='table' and w.schema==1 and w.account==account_id() and w.owner==record.owner
        and w.gear==tostring(id) and w.family==record.pattern and w.source==record.source
        and w.target==target and w.generation==record.generation38 and table.equals(rec,w.before)
end
function Lane.commit_mark65(mod,record,id,item,before_write89)
    local w=record.h40_rebind65
    if w==nil then return true end
    local rec,known,state,book=mark_record65(mod,id)
    if not known or not rec or w.schema~=1 or w.account~=account_id() or w.owner~=record.owner or w.gear~=tostring(id)
        or w.family~=record.pattern or w.target~=record.target or w.source~=record.source or w.generation~=record.generation38
        or rec.character_id~=w.owner or rec.family~=w.family or type(item)~='table' or current_mark(item)~=w.target
        or item.parent_pattern~=w.family or (item.name or item.id)~=record.target_master
        or Policy.signature(item.perks)~=w.perks or Policy.signature(item.traits)~=w.traits then return false end
    local settled=rec.rebind65
    if rec.mark==w.target and type(settled)=='table' and settled.generation==w.generation and settled.source==w.source
        and settled.target==w.target and settled.family==w.family then return true end
    if not table.equals(rec,w.before) then return false end
    local updated=table.clone(rec)
    -- Preserve old completion history and actual native T4 traits. Re-evaluate
    -- the new profile with the existing multiset planner; matching slots do
    -- not generate a mutation or a second purchase.
    updated.rebind65={source=w.source,target=w.target,family=w.family,generation=w.generation,
        prior_target_signature=rec.target_signature,prior_completed=rec.completed_once==true,
        perks=w.perks,traits=w.traits}
    updated.mark=w.target;updated.target_signature=nil
    for _,kind in ipairs({'perks','traits'}) do
        if type(rec[kind])=='table' then
            updated[kind]=table.clone(rec[kind]);updated[kind].done=false
        end
    end
    if before_write89 and not before_write89('H40_MARK_READBACK_LOCAL_WRITE89') then return false end
    if not mark_persist65(mod,state,book,id,updated) then return false end
    log(mod,'MK_REBIND65 state=TARGET_READBACK_PERSISTED source='..w.source..' target='..w.target)
    return true
end

-- Inspect only the current authenticated owner's independent terminal proofs.
-- Unknown prior receipts still fence all new economic routes.
function Lane.terminal_pending91(mod,character)
    local account=account_id()
    if not account or type(character)~='string' or character=='' then return false end
    local dmf=get_mod('DMF')
    if not dmf or type(dmf._get_setting_value)~='function' then return false end
    local ok,raw=pcall(dmf._get_setting_value,mod:get_name(),LEDGER_KEY)
    local book=ok and type(raw)=='table' and raw[account]
    if type(book)~='table' or book.version~=1 or type(book.mastery_h40)~='table' then return false end
    local Farm=host:io_dofile(root .. 'BetterInventory_h40_mastery117')
    for pattern,row in pairs(book.mastery_h40) do
        local proof=Farm.terminal_witness90(account,pattern,row)
        if proof and proof.owner==character then return true end
    end
    return false
end
-- A disposable local GET consumer. The upstream native producer is never
-- canceled by an optional owner, and late responses cannot reach its journal.
function Lane.retire_fodder_read91(mod,force)
    local work=Lane.terminal_read91
    if not work or work.mod~=mod then return false end
    local canceled=work.native and type(work.native.is_canceled)=='function' and work.native:is_canceled()
    local t=read_clock55()
    if not force and not canceled and t and t>=work.started and t<work.deadline then
        if t<(work.next_scope_check92 or 0) then return false end
        work.next_scope_check92=t+1
        -- No journal reads in a frame poll. The complete exact receipt
        -- preimage is still required by the callback and terminal writer.
        if not work.scope_valid92 then return false end
        local checked,qualified=pcall(work.scope_valid92)
        if checked and qualified then return false end
    end
    Lane.terminal_read91=nil
    if work.consumer:is_pending() then work.consumer:reject('FODDER_TERMINAL_READ_RETIRED91') end
    return true
end
function Lane.wrap_fodder_read91(mod,valid,producer,scope_valid92)
    local t=read_clock55()
    if not t or Lane.terminal_read91 or not valid() then return Promise.rejected('FODDER_TERMINAL_READ_SCOPE91') end
    local work={mod=mod,valid=valid,scope_valid92=scope_valid92,started=t,deadline=t+45,next_scope_check92=t+1,consumer=Promise.new()}
    Lane.terminal_read91=work
    local function settle(ok,value)
        if Lane.terminal_read91~=work then return end
        Lane.terminal_read91=nil
        local checked,qualified=pcall(valid)
        if not work.consumer:is_pending() then return end
        if ok and checked and qualified then work.consumer:resolve(value)
        else work.consumer:reject('FODDER_TERMINAL_READ_UNKNOWN91') end
    end
    local ok,native=pcall(producer)
    if not ok or not native or type(native.next)~='function' then settle(false);return work.consumer end
    work.native=native
    local bound=pcall(native.next,native,function(value)settle(true,value)end,function()settle(false)end)
    if not bound then settle(false) end
    return work.consumer
end
function Lane.next_owner61(mod,menu_scope64)
    local owner=account_id()
    local root=mod:get(LEDGER_KEY)
    local book=owner and type(root)=='table' and root[owner]
    local choices={}
    for pattern,row in pairs(type(book)=='table' and type(book.mastery_h40)=='table' and book.mastery_h40 or {}) do
        local intent=type(row)=='table' and row.fodder_intent
        if type(intent)=='table' and intent.schema64==1 and intent.save_account==owner and intent.family==pattern
            and type(intent.owner)=='string' then
            choices[#choices+1]={owner=intent.owner,gear_id=intent.id,pattern=pattern,rank=1,tier=4,recovery64=true}
        end
    end
    for pattern,row in pairs(type(book)=='table'  and type(book.mastery_wait146)=='table' and book.mastery_wait146 or {}) do
        if type(row)=='table' and row.account_id==owner and type(row.next_context60)=='string' then
            local tier=row.acquisition_priority60
            local route=row.selected_route62
            if (tier==1 or tier==2) and type(row.next_gear60)=='string' then
                choices[#choices+1]={owner=row.next_context60,gear_id=row.next_gear60,pattern=pattern,rank=3,tier=tier}
            elseif tier==3 and type(row.next_gear60)=='string' and type(route)=='table' and route.phase=='SELECTED' and type(route.scope)=='table'
                and route.owner==row.next_context60 and route.obsolete==row.next_gear60 and route.offer==row.next_offer60
                and route.scope.progression_save61==owner and route.scope.progression_pattern61==pattern
                and route.scope.progression_old61==route.obsolete and route.scope.progression_wave61==route.wave then
                choices[#choices+1]={owner=route.owner,gear_id=route.obsolete,pattern=pattern,rank=3,tier=tier,route=table.clone(route)}
            elseif tier==4 and type(row.selected_route64)=='table' then
                local selected=row.selected_route64
                if selected.phase=='SELECTED' and selected.save_account==owner and selected.family==pattern
                    and selected.owner==row.next_context60 and selected.offer==row.next_offer60
                    and type(selected.identity)=='table' and selected.identity.owner==selected.owner then
                    choices[#choices+1]={owner=selected.owner,pattern=pattern,rank=3,tier=4,route=table.clone(selected)}
                end
            end
        end
    end
    if menu_scope64 then for i=#choices,1,-1 do if choices[i].tier==4 then table.remove(choices,i) end end end
    table.sort(choices,function(a,b) if a.rank~=b.rank then return a.rank<b.rank end;if a.tier~=b.tier then return a.tier<b.tier end return a.pattern<b.pattern end)
    return choices[1]
end
-- Exact selected plan retirement; a purchase receipt remains independent
-- and is never removed or reinterpreted here. Replan only on proved changes.
function Lane.clear_selected_route63(mod,hint,why)
    local account=account_id()
    local root=mod:get(LEDGER_KEY)
    local book=account and type(root)=='table' and root[account]
    local row=type(book)=='table' and type(book.mastery_wait146)=='table' and book.mastery_wait146[hint.pattern]
    if type(row)~='table' or row.account_id~=account or row.acquisition_priority60~=3 or type(row.selected_route62)~='table'
        or not table.equals(row.selected_route62,hint.route) then return false end
    local updated=table.clone(root);local next_row=updated[account].mastery_wait146[hint.pattern]
    next_row.selected_route62=false;next_row.next_context60=false;next_row.next_offer60=false;next_row.next_gear60=false;next_row.deferred_reason=why
    local ok,saved=pcall(function()
        mod:set(LEDGER_KEY,updated,false)
        local dmf=get_mod('DMF')
        if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
        dmf.save_unsaved_settings_to_file()
        local actual=Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY)
        return type(actual)=='table' and table.equals(updated,actual)
    end)
    return ok and saved==true and account_id()==account
end
function Lane.run(mod,token,deps,options)
    local points_only=type(options)=='table' and options.points_only==true
    local independent_points104=points_only and options.independent_points104==true
    local fodder_only=type(options)=='table' and options.fodder_only==true
    if fodder_only and (type(options)~='table' or options.progression_authorized60~=true) then
        return Promise.resolved({blocked=true,reason='final_mastery_phase_not_authorized'})
    end
    if not mod or mod:get('h40_auto_craft117_enabled')~=true then
        return Promise.resolved({disabled=true})
    end
    local owner=account_id()
    if independent_points104 and (not deps.point_turn107 or owner~=deps.point_turn107.saved) then
        return Promise.resolved({blocked=true,reason='point_account_changed107'})
    end
    if not owner then return Promise.resolved({blocked=true,reason='account_identity_unavailable'}) end
    local root_book=mod:get(LEDGER_KEY)
    if root_book~=nil and type(root_book)~='table' then
        return Promise.resolved({blocked=true,reason='invalid_persistent_ledger'})
    end
    root_book=table.clone_instance(root_book or {})
    local book=root_book[owner] or {version=1,items={}}
    if book.version~=1 or type(book.items)~='table' then
        return Promise.resolved({blocked=true,reason='unsupported_persistent_ledger'})
    end
    if independent_points104 and (book.mastery_h40~=nil and type(book.mastery_h40)~='table'
        or book.mastery_wait146~=nil and type(book.mastery_wait146)~='table') then
        return Promise.resolved({blocked=true,reason='mastery_journal_shape_unknown107'})
    end
    root_book[owner]=book
    local counts={items=0,skipped=0,matched=0,trait_posts=0,mastery_posts=0,deferred=0,
        completed_count=0,not_applicable_count=0,not_actionable_count=0,
        actionable_pending_count=0,waiting_native_ack_count=0,uncertain_transaction_count=0,
        retryable_error_count=0,missing_required_data_count=0,protected_count=0,failed_count=0,
        blocking_count=0,item_results={}}
    local catalog_cache={}
    local mastery_catalog_cache={} -- HOTFIX126: slim, account-point-only catalog
    local mastery_cache={}
    local economy=host:io_dofile(root .. 'auto_crafter/core/mastery_economy123')
    if type(economy)~='table' or type(economy.rules)~='function' then
        return Promise.resolved({blocked=true,reason='mastery_economy123_unavailable'})
    end
    local backend=Backend.new({mastery_economy=economy,mutation_guard=deps.mutation_guard63})
    local blocked=false
    local function current()
        return deps.context_is_current(mod,token)==true
          and mod:get('h40_auto_craft117_enabled')==true
          and account_id()==owner
    end
    local function persist()
        if not current() then return false end
        local ok,saved=pcall(function()
            -- In fodder-only mode the existing nested MK36 owner may have
            -- committed an H40 physical rebind. It owns items; this lane owns
            -- the Mastery receipt/selection maps. Do not overwrite that rebind.
            if fodder_only then
                local latest=mod:get(LEDGER_KEY)
                local current_book=type(latest)=='table' and latest[owner]
                if current_book~=nil then
                    if type(current_book)~='table' or current_book.version~=1 or type(current_book.items)~='table' then return false end
                    book.items=table.clone(current_book.items)
                end
            end
            local result=mod:set(LEDGER_KEY,root_book,false)
            if result==false then return false end
            local dmf=get_mod("DMF")
            if not dmf or type(dmf.save_unsaved_settings_to_file)~="function" then return false end
            dmf.save_unsaved_settings_to_file()
            local actual=Application.user_setting("mods_settings",mod:get_name(),LEDGER_KEY)
            return type(actual)=="table" and table.equals(root_book,actual)
        end)
        return ok and saved==true and current()
    end
    local function fodder_receipt_current90(pattern,intent,last,blocked)
        if not current() then return false end
        local ok,match=pcall(function()
            local actual=Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY)
            local account=type(actual)=='table' and actual[owner]
            local rows=type(account)=='table' and account.version==1 and account.mastery_h40
            local row=type(rows)=='table' and rows[pattern]
            return type(row)=='table' and type(row.fodder_intent)=='table' and table.equals(row.fodder_intent,intent) and row.fodder_blocked==blocked
                and (last==nil and row.fodder_last64==nil or type(last)=='table' and type(row.fodder_last64)=='table' and table.equals(row.fodder_last64,last))
        end)
        return ok and match==true and current()
    end
    local function equal91(a,b)
        return a==b or type(a)=='table' and type(b)=='table' and table.equals(a,b)
    end
    local function persist_allocation104(pattern,expected,replacement)
        if not current() then return false end
        local ok,saved=pcall(function()
            local latest=mod:get(LEDGER_KEY)
            local actual=Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY)
            if not equal91(latest,actual) and not (latest==nil and actual==nil) then return false end
            if latest~=nil and type(latest)~='table' then return false end
            local updated=table.clone_instance(latest or {})
            local fresh=updated[owner] or {version=1,items={}}
            if type(fresh)~='table' or fresh.version~=1 or type(fresh.items)~='table'
                or (fresh.mastery_h40~=nil and type(fresh.mastery_h40)~='table') then return false end
            fresh.mastery_h40=fresh.mastery_h40 or {}
            if not equal91(fresh.mastery_h40[pattern],expected) then return false end
            if independent_points104 and (fresh.mastery_wait146~=nil and type(fresh.mastery_wait146)~='table'
                or not equal91(fresh.mastery_wait146 and fresh.mastery_wait146[pattern],
                    book.mastery_wait146 and book.mastery_wait146[pattern])) then return false end
            fresh.mastery_h40[pattern]=table.clone_instance(replacement)
            updated[owner]=fresh
            local dmf=get_mod('DMF')
            if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
            if mod:set(LEDGER_KEY,updated,false)==false then return false end
            dmf.save_unsaved_settings_to_file()
            if not equal91(updated,Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY))
                or not equal91(updated,mod:get(LEDGER_KEY)) then return false end
            root_book=table.clone_instance(updated)
            for k in pairs(book) do book[k]=nil end
            for k,v in pairs(root_book[owner]) do book[k]=v end
            book.mastery_wait146=book.mastery_wait146 or {}
            root_book[owner]=book
            return true
        end)
        return ok and saved==true and current()
    end
    local function terminal_scope91(pattern,row,economic)
        if not current() then return nil end
        local latest=mod:get(LEDGER_KEY)
        local actual=Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY)
        local fresh=type(latest)=='table' and latest[owner]
        if not equal91(latest,actual) or type(fresh)~='table' or fresh.version~=1
            or type(fresh.mastery_h40)~='table' or not equal91(fresh.mastery_h40[pattern],row)
            or not equal91(type(fresh.mastery_wait146)=='table' and fresh.mastery_wait146[pattern] or nil,economic) then return nil end
        return latest,fresh
    end
    local function terminal_current91(pattern,row,economic)
        if not current() then return false end
        local ok,matched=pcall(function()
            local dmf=get_mod('DMF')
            if not dmf or type(dmf._get_setting_value)~='function' then return false end
            local raw=dmf._get_setting_value(mod:get_name(),LEDGER_KEY)
            local actual=Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY)
            for _,root91 in ipairs({raw,actual}) do
                local fresh=type(root91)=='table' and root91[owner]
                if type(fresh)~='table' or fresh.version~=1
                    or fresh.mastery_h40~=nil and type(fresh.mastery_h40)~='table'
                    or not equal91(fresh.mastery_h40 and fresh.mastery_h40[pattern],row)
                    or not equal91(type(fresh.mastery_wait146)=='table' and fresh.mastery_wait146[pattern] or nil,economic) then return false end
            end
            return type(raw)=='table' and type(actual)=='table'
        end)
        return ok and matched==true and current()
    end
    local function terminal_persist91(pattern,row,economic,settled,next_economic)
        local ok,saved=pcall(function()
            local latest,fresh=terminal_scope91(pattern,row,economic)
            if not latest or not current() then return false end
            local dmf=get_mod('DMF')
            if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
            local replacement=table.clone(row)
            replacement.fodder_last64=table.clone(settled);replacement.fodder_intent=nil;replacement.fodder_blocked=nil
            fresh.mastery_h40[pattern]=replacement
            fresh.mastery_wait146=fresh.mastery_wait146 or {}
            fresh.mastery_wait146[pattern]=table.clone(next_economic)
            if mod:set(LEDGER_KEY,latest,false)==false then return false end
            dmf.save_unsaved_settings_to_file()
            return equal91(latest,Application.user_setting('mods_settings',mod:get_name(),LEDGER_KEY))
                and equal91(latest,mod:get(LEDGER_KEY))
        end)
        return ok and saved==true and current()
    end
    local function snapshot()
        return deps.fresh_snapshot()
    end
    local safety79=mod:io_dofile(root .. 'BetterInventory_cleanup_safety28')
    local function find_fresh(entry)
        if safety79.weapon107_hold79(mod,entry.gear_id) then return Promise.resolved(nil) end
        return snapshot():next(function(state)
            local found=state and state.by_id and state.by_id[entry.gear_id]
            if not found or found.character_id~=entry.character_id
                or found.item.parent_pattern~=entry.item.parent_pattern then return nil end
            return found
        end)
    end
    local function ensure_record(entry)
        local key=tostring(entry.gear_id)
        local rec=book.items[key]
        if rec and (rec.family~=entry.item.parent_pattern or rec.character_id~=entry.character_id) then
            rec.blocked=true
            return rec,'physical_identity_changed'
        end
        if not rec then
            rec={family=entry.item.parent_pattern,character_id=entry.character_id,
                 mark=entry.template,ever_written=false,scanned=true}
            book.items[key]=rec
            if not persist() then return nil,'ledger_not_persisted' end
        end
        return rec
    end
    local function catalog_for(entry)
        local key=tostring(entry.item.parent_pattern)..'@'..tostring(entry.item.name)
        local witness=material_cache55(mod,owner)
        local prior=catalog_cache[key]
        local now=read_clock55()
        local serial=witness.serial57
        if prior and prior.witness==witness and prior.serial57==serial and now and now>=prior.stamp and now-prior.stamp<=300 then
            Lane.store_material_targets55(mod,entry,prior.catalog,current,witness,prior.stamp,serial)
            return Promise.resolved(prior.catalog)
        end
        return backend:discover_weapon_catalog({master_id=entry.item.name,parent_pattern=entry.item.parent_pattern})
            :next(function(catalog)
                local stamp=read_clock55()
                if not current() or material_cache55(mod,owner)~=witness or witness.serial57~=serial then return nil end
                if catalog and catalog.available and stamp then
                    catalog_cache[key]={catalog=catalog,witness=witness,stamp=stamp,serial57=serial}
                    Lane.store_material_targets55(mod,entry,catalog,current,witness,stamp,serial)
                end
                return catalog
            end):catch(function() return nil end)
    end
    -- HOTFIX126: Mastery point purchases require only the native weapon trait
    -- category and its sticker book. Never fetch crafting metadata, perks,
    -- item Power, or the full weapon catalog in this account-wide lane.
    -- In particular, each redundant get_item_crafting_metadata in HOTFIX125
    -- delayed the free-point phase by a full backend request per family.
    local function mastery_catalog_for(entry)
        local item=entry and entry.item
        local pattern=item and item.parent_pattern
        local name=item and item.name
        if type(pattern)~='string' then return Promise.resolved(nil) end
        -- Prefer the exact native category mapping used by the game's
        -- MasteryService.purchase_traits. No physical weapon is required.
        local ok_native,native_category=pcall(Mastery.get_pattern_id_to_category_id,pattern)
        if ok_native and type(native_category)=='string' and native_category~='' then
            if independent_points104 and not current() then return Promise.resolved(nil) end
            local p=backend:get_trait_sticker_book(native_category,false,true)
            if independent_points104 then p=deps.point_read107(p,'point_stickers107') end
            return p:next(function(blessings)
                if type(blessings)~='table' or #blessings==0 then return nil end
                local catalog={available=true,trait_category=native_category,blessings=blessings}
                if not independent_points104 then mastery_catalog_cache[pattern]=catalog end
                return catalog
            end):catch(function() return nil end)
        end
        return Promise.resolved(nil)
    end
    local function mastery_for(entry)
        local family=entry.item.parent_pattern
        if mastery_cache[family] then return Promise.resolved(mastery_cache[family]) end
        return deps.get_mastery(family):next(function(data)
            if type(data)=='table' and next(data) then mastery_cache[family]=data end
            return data
        end):catch(function() return nil end)
    end
    local function eligible_action(entry,kind,index,target,catalog,mastery)
        if kind=='perks' then
            local max=known_perk_rank(mastery)
            return max and max >= target.rarity, max and 'perk_mastery_locked' or 'perk_mastery_unknown'
        end
        return read_book_status(catalog,target.id,target.rarity)=='seen','blessing_not_unlocked'
    end
    local function native_recipe(entry,kind,index,target)
        local recipe=CraftingSettings and CraftingSettings.recipes and CraftingSettings.recipes[kind=='perks' and 'replace_perk' or 'replace_trait']
        if type(recipe)~='table' or type(recipe.is_valid_item)~='function' or type(recipe.can_craft)~='function' then return nil,'native_recipe_missing' end
        local ok,valid=pcall(recipe.is_valid_item,entry.item)
        if not ok or valid~=true then return nil,'native_item_ineligible' end
        local ok_item,target_item=pcall(MasterItems.get_item,target.id)
        -- Target kind is already checked against the LIVE per-weapon catalog.
        -- Do not guess an item_type enum across Darktide content revisions.
        if not ok_item or type(target_item)~='table'
          or type(target_item.name)~='string' or target_item.name~=target.id then
            return nil,'target_master_item_missing'
        end
        local args={item=entry.item,tiers={target.rarity},trait_ids={target.id},trait_master_ids={target.id},
            perk_ids={target.id},perk_master_ids={target.id}, existing_trait_index=index,existing_perk_index=index}
        -- The native UI supplies the SELECTED tier as item.rarity to can_craft.
        -- MasterItems entries may not carry that runtime override; use a proxy,
        -- never mutate the global MasterItems catalogue.
        local tiered=setmetatable({rarity=target.rarity},{__index=target_item})
        local ctx={trait_items={tiered},perk_items={tiered}}
        local ok_c,allowed=pcall(recipe.can_craft,args,ctx)
        if not ok_c or allowed~=true then return nil,'native_crafting_rejected' end
        local raw=ReplacementPolicy.live_recipe_cost(kind=='perks' and 'replace_perk' or 'replace_trait',entry.item,target.rarity)
        local cost=Policy.normalized_cost(raw)
        if not cost then return nil,'native_cost_unknown' end
        return raw,cost
    end
    local canonical_in_state46
    local function perform_trait(entry,rec,kind,action,targets,catalog,mastery)
        local old=entry.item[kind]
        local record=rec[kind]
        local allowed,why=eligible_action(entry,kind,action.index,action.target,catalog,mastery)
        if not allowed then return Promise.resolved('locked:'..tostring(why)) end
        local raw,cost=native_recipe(entry,kind,action.index,action.target)
        if not raw then return Promise.resolved('invalid:'..tostring(cost)) end
        return deps.combined_wallets():next(function(wallet)
            if not current() then return 'context_changed' end
            if not Policy.reserve(wallet,cost,FLOOR_TRAITS) then return 'reserve' end
            local crafting=Managers and Managers.data_service and Managers.data_service.crafting
            local method=crafting and crafting[kind=='perks' and 'replace_perk_in_weapon' or 'replace_trait_in_weapon']
            if type(method)~='function' then return 'crafting_api_missing' end
            return snapshot():next(function(state46)
                local fresh=state46 and state46.by_id and state46.by_id[entry.gear_id]
                if not fresh or fresh.character_id~=entry.character_id or (state46.preset_gaps or 0)>0
                    or fresh.linked_reserved72 or not canonical_in_state46(fresh,state46) then return 'changed_before_post' end
                if not fresh or fresh.template~=entry.template or fresh.power~=entry.power
                  or fresh.rarity~=entry.rarity or Policy.signature(fresh.item[kind])~=Policy.signature(old)
                  or not current() then return 'changed_before_post' end
                local persisted=record.last==Policy.signature(old) and record.blocked~=true
                if not persisted then return 'unexpected_record_state' end
                local expected={fresh.item[kind][1],fresh.item[kind][2]}
                expected[action.index]=action.target
                record.inflight={index=action.index,target=action.target,expected_signature=Policy.signature(expected)}
                rec.ever_written=true
                if not persist() then record.inflight=nil; return 'ledger_not_persisted' end
                local args=kind=='perks' and {entry.gear_id,action.index,action.target.id,raw,action.target.rarity}
                       or {entry.gear_id,action.index,action.target.id,action.target.rarity,raw}
                return deps.call_method(crafting,method,unpack(args)):next(function()
                    deps.refresh_after_mutation()
                    return find_fresh(entry):next(function(after)
                        if not current() or not after or after.template~=entry.template or not Policy.intent_readback34(record,after.item[kind]) then
                            record.blocked=true;record.block_reason='unconfirmed_previous_post'
                            persist()
                            return 'write_unconfirmed'
                        end
                        local reconciled=Policy.reconcile_group(rec,kind,after.item[kind])
                        if not reconciled then return 'write_unconfirmed' end
                        record.done=Policy.multiset_matches(after.item[kind],targets[kind])
                        if not persist() then record.blocked=true; return 'ledger_not_persisted' end
                        counts.trait_posts=counts.trait_posts+1
                        return 'written'
                    end)
                end):catch(function()
                    -- A timeout/rejection is not proof that the POST did not commit.
                    record.blocked=true
                    persist()
                    return 'ambiguous_post_result'
                end)
            end)
        end)
    end
    canonical_in_state46=function(entry,state)
        local groups,used={},{}
        for _,e in ipairs(state and state.all or {}) do
            if e.character_id==entry.character_id and e.template==entry.template
                and e.item and e.item.parent_pattern==entry.item.parent_pattern and e.strict_godroll==true then
                groups[#groups+1]=e;if e.equipped then used[e.gear_id]=true end
            end
        end
        if #groups==1 then return groups[1].gear_id==entry.gear_id end
        local keeper=ReplacementPolicy.canonical43(groups,used)
        return keeper and keeper.gear_id==entry.gear_id or false
    end
    local function process_entry(entry,state)
        if safety79.weapon107_hold79(mod,entry.gear_id) then return Promise.resolved('keeper_intent_pending79') end
        if not current() then return Promise.resolved('context_changed') end
        local mark_intents=mod:get('_betterinventory_mk36_intents')
        if mark_intents~=nil then
            if type(mark_intents)~='table' then return Promise.resolved('uncertain_native_intent') end
            local mark=mark_intents[tostring(entry.gear_id)]
            if mark~=nil then
                local terminal=type(mark)=='table' and mark.owner==entry.character_id and mark.account==owner
                    and type(entry.item)=='table' and mark.pattern==entry.item.parent_pattern
                    and (mark.status=='TARGET_CONFIRMED' and mark.target==entry.template
                        or mark.status=='REJECTED_NATIVE' and mark.source==entry.template)
                if not terminal then return Promise.resolved('uncertain_native_intent') end
            end
        end
        if type(entry.item)~='table' or type(entry.item.parent_pattern)~='string' or type(entry.item.name)~='string' then
            return Promise.resolved('item_identity_unavailable')
        end
        local rec,reason=ensure_record(entry)
        if not rec or rec.blocked then return Promise.resolved(reason or 'record_blocked') end
        -- A persisted native request has priority over item eligibility. A
        -- lower current Power cannot make an unresolved previous POST vanish.
        for _,kind in ipairs({'perks','traits'})do
            local group=rec[kind]
            if type(group)=='table' and (group.inflight~=nil or group.blocked==true) then
                -- A current UUID/family alone is not enough after a manual Mk change.
                if rec.mark~=entry.template then return Promise.resolved('uncertain_native_intent') end
                local ok,why=Policy.reconcile_group(rec,kind,entry.item[kind])
                if not ok then
                    persist()
                    log(mod,string.format('RECOVERY34 gear_id=%s group=%s intent=%s reason=%s',
                        tostring(entry.gear_id),kind,tostring(group.inflight~=nil),tostring(why)))
                    return Promise.resolved(why=='manual_edit_detected' and 'manual_change_frozen' or 'uncertain_native_intent')
                end
                if why=='previous_post_confirmed' then
                    if not persist() then return Promise.resolved('ledger_not_persisted') end
                    log(mod,string.format('RECOVERY34 gear_id=%s group=%s result=FULL_READBACK_MATCH_NO_RESEND ack=NOT_INFERRED',
                        tostring(entry.gear_id),kind))
                end
            end
        end
        local profile_class=Profiles.by_class[canonical(entry.archetype)]
        local current_profile=profile_class and profile_class[entry.template]
        if current_profile and current_profile.read_only43 then return Promise.resolved('no_safe_2plus2:'..provisional_reason45(current_profile)) end
        if rec.mark~=entry.template then
            if rec.ever_written or rec.completed_once then return Promise.resolved('mark_changed_reverse_pending') end
            -- A pre-crafting, manually changed Mk does not create a new UUID.
            rec.mark=entry.template
            rec.perks=nil;rec.traits=nil;rec.target_signature=nil
            if not persist() then return Promise.resolved('ledger_not_persisted') end
        end
        if entry.linked_reserved72 then return Promise.resolved('linked_replacement_reserved72') end
        if not canonical_in_state46(entry,state) then return Promise.resolved('surplus_canonical46') end
        if entry.power<400 then return Promise.resolved('below_400') end
        if type(entry.item.perks)~='table' or #entry.item.perks<2
          or type(entry.item.traits)~='table' or #entry.item.traits<2 then
            return Promise.resolved('native_slots_missing')
        end
        local unchanged=rec.perks and rec.traits and rec.perks.done==true and rec.traits.done==true
        if unchanged then
            local ok1=Policy.reconcile_group(rec,'perks',entry.item.perks)
            local ok2=Policy.reconcile_group(rec,'traits',entry.item.traits)
            if not ok1 or not ok2 then persist(); return Promise.resolved('manual_change_frozen') end
            rec.completed_once=true
            if not persist() then return Promise.resolved('ledger_not_persisted') end
            counts.matched=counts.matched+1
            return Promise.resolved('done')
        end
        return catalog_for(entry):next(function(catalog)
            if not catalog then return 'catalog_unavailable' end
            local targets,why=resolve_targets(entry,catalog)
            if not targets then return 'no_safe_2plus2:'..tostring(why) end
            local key=full_target_key(targets)
            if rec.target_signature and rec.target_signature~=key then
                rec.blocked=true;persist();return 'target_changed_protect_old_item'
            end
            rec.target_signature=key
            local ok1=Policy.ensure_group(rec,'perks',entry.item.perks)
            local ok2=Policy.ensure_group(rec,'traits',entry.item.traits)
            if not ok1 or not ok2 then persist();return 'manual_change_frozen' end
            if not persist() then return 'ledger_not_persisted' end
            return mastery_for(entry):next(function(mastery)
                if not mastery then return 'mastery_unavailable' end
                local chain=Promise.resolved('done')
                for _,kind in ipairs({'perks','traits'}) do
                    chain=chain:next(function(previous)
                        local previous_kind=Lane.classify_status31(previous,entry)
                        if previous_kind=='UNCERTAIN_TRANSACTION' or previous_kind=='RETRYABLE_ERROR'
                            or previous_kind=='MISSING_REQUIRED_DATA' or previous_kind=='FAILED' then return previous end
                        if not current() or counts.trait_posts>=MAX_TRAIT_POSTS then return 'pass_limit' end
                        return find_fresh(entry):next(function(live)
                            if not live then return 'disappeared' end
                            local group=rec[kind]
                            local ok=Policy.reconcile_group(rec,kind,live.item[kind])
                            if not ok then persist();return 'manual_change_frozen' end
                            if group.done then return 'already_done' end
                            local plan,why_plan=Policy.plan_group(live.item[kind],targets[kind])
                            if not plan then return 'plan_'..tostring(why_plan) end
                            if #plan==0 then
                                group.done=true
                                persist()
                                return 'already_correct'
                            end
                            local chosen
                            for _, action in ipairs(plan) do
                                if eligible_action(live,kind,action.index,action.target,catalog,mastery) then
                                    chosen=action;break
                                end
                            end
                            if not chosen then return 'waiting_for_mastery' end
                            return perform_trait(live,rec,kind,chosen,targets,catalog,mastery)
                        end)
                    end)
                end
                return chain:next(function(status)
                    if Policy.finished(rec) then
                        rec.completed_once=true
                        persist()
                        counts.matched=counts.matched+1
                    end
                    return status
                end)
            end)
        end):catch(function() return 'unexpected_error' end)
    end
    local function run_entries()
        return snapshot():next(function(state)
            if not state or type(state.all)~='table' or (state.preset_gaps or 0)>0 then
                return {blocked=true,reason='account_or_preset_snapshot_incomplete'}
            end
            local sorted={}
            for _,entry in ipairs(state.all) do sorted[#sorted+1]=entry end
            table.sort(sorted,Policy.priority)
            local chain=Promise.resolved()
            local duplicate_counts,prepared={},{}
            local discoveries46=0
            for _,entry in ipairs(sorted) do
                if entry.strict_godroll and entry.template then
                    local k=tostring(entry.character_id)..'@'..entry.template
                    duplicate_counts[k]=(duplicate_counts[k] or 0)+1
                end
            end
            for _,entry in ipairs(sorted) do
                local k=tostring(entry.character_id)..'@'..tostring(entry.template)
                local class=canonical(entry.archetype)
                local configured=Profiles.by_class and Profiles.by_class[class] and Profiles.by_class[class][entry.template]
                local key=tostring(entry.character_id)..'@'..class..'@'..tostring(entry.item and entry.item.parent_pattern)..'@'..tostring(entry.template)
                local cache=mod._bi_material_targets47
                local known=cache and cache.account==owner and cache.targets and cache.targets[key]
                if entry.strict_godroll and configured and not configured.read_only43 and not known and not prepared[key] and discoveries46<12 then
                    discoveries46=discoveries46+1
                    prepared[key]=true
                    chain=chain:next(function()
                        if not current() then return end
                        return catalog_for(entry)
                    end)
                end
            end
            local count=#sorted
            local start=count>0 and math.max(1,math.min(count,tonumber(book.scan_cursor) or 1)) or 1
            local visits=math.min(MAX_ITEMS_PER_PASS,count)
            for offset=0,visits-1 do
                local entry=sorted[((start+offset-1)%count)+1]
                chain=chain:next(function()
                    if blocked or not current() or counts.trait_posts>=MAX_TRAIT_POSTS then return end
                    counts.items=counts.items+1
                    return process_entry(entry,state):next(function(status)
                        local kind=Lane.record_status31(counts,status,entry)
                        if kind=='UNCERTAIN_TRANSACTION' then
                            blocked=true;counts.blocked=true;counts.reason='uncertain_native_intent'
                        end
                        local rec=book.items[tostring(entry.gear_id)]
                        local signature=tostring(status)..':'..tostring(entry.power)..':'..tostring(entry.rarity)
                        if not rec or rec.last_status31~=signature then
                            log(mod,string.format('GEAR31 gear_id=%s character=%s power=%s rarity=%s mk=%s status=%s reason=%s',
                                tostring(entry.gear_id),tostring(entry.character_id),tostring(entry.power),
                                tostring(entry.rarity),tostring(entry.template),kind,tostring(status)))
                            if rec then rec.last_status31=signature end
                        end
                    end)
                end)
            end
            return chain:next(function()
                -- Advance only across actually visited entries. On a genuine
                -- outstanding intent, revisit that gear rather than skipping 96.
                if count>0 then
                    local visited=counts.items
                    if blocked and visited>0 then visited=visited-1 end
                    book.scan_cursor=((start+visited-1)%count)+1
                end
                -- A mission transition is not a corrupted ledger. Keep the
                -- fail-closed stop but make its cause inspectable in the log.
                if not current() then return {blocked=true,reason='context_changed_before_cursor_save135'} end
                if not persist() then return {blocked=true,reason='scan_cursor_not_persisted'} end
                return counts
            end)
        end)
    end
    local function reverse_changed_marks()
        -- A player's Mk switch after an automatic trait write is undone once.
        -- Never guess a mark_id: only use an unlocked native Mastery mark.
        return snapshot():next(function(state)
            local chain=Promise.resolved(true)
            for _,entry in ipairs(state and state.all or {}) do
                local rec=book.items[entry.gear_id]
                if rec and (rec.ever_written or rec.completed_once) and entry.template~=rec.mark and not rec.blocked and not entry.linked_reserved72 then
                    chain=chain:next(function(ok)
                        if not ok or not current() or safety79.weapon107_hold79(mod,entry.gear_id) then return false end
                        local intents=mod:get('_betterinventory_mk36_intents')
                        -- Never reverse a dispatched or confirmed authorized
                        -- change merely because ledger readback is incomplete.
                        if intents~=nil and (type(intents)~='table' or intents[tostring(entry.gear_id)]~=nil) then
                            log(mod,'MK_REBIND65 state=MARK_INTENT_RECONCILIATION_REQUIRED')
                            local pending=type(intents)=='table' and intents[tostring(entry.gear_id)]
                            return type(pending)=='table' and pending.account==owner and pending.owner==entry.character_id
                                and pending.pattern==rec.family and tostring(pending.gear_id or entry.gear_id)==tostring(entry.gear_id)
                        end
                        return deps.get_mastery(rec.family):next(function(data)
                            local marks_ok,marks=pcall(Mastery.get_all_mastery_marks,data)
                            if not marks_ok or type(marks)~='table' then return false end
                            local mark_id
                            for _,mark in ipairs(marks) do
                                local item=mark.item
                                if mark.unlocked and item and (item.weapon_progression_template or item.weapon_template)==rec.mark then
                                    mark_id=item.name or item.id;break
                                end
                            end
                            local service=Managers and Managers.data_service and Managers.data_service.mastery
                            if not mark_id or not service or type(service.switch_mark)~='function' then return false end
                            local safety=mod:io_dofile(root .. 'BetterInventory_cleanup_safety28')
                            local links=safety.progression_links61(mod)
                            local role=safety.progression_role71(links,entry.character_id,entry.gear_id)
                            if role~='UNBOUND' then return false end
                            return deps.call_method(service,service.switch_mark,entry.gear_id,mark_id):next(function()
                                deps.refresh_after_mutation()
                                return find_fresh(entry):next(function(fresh)
                                    if not fresh or fresh.template~=rec.mark then
                                        rec.blocked=true;persist();return false
                                    end
                                    return true
                                end)
                            end):catch(function()
                                rec.blocked=true;persist();return false
                            end)
                        end):catch(function() return false end)
                    end)
                end
            end
            return chain
        end)
    end
    -- Mastery allocation and fodder engine are intentionally separate from
    -- 2+2 item writes, so a failed XP purchase never repeats a trait change.
    local function mastery_lane()
        local Farm=host:io_dofile(root .. 'BetterInventory_h40_mastery117')
        return Farm.run(mod,token,{owner=owner,book=book,backend=backend,
            fresh_snapshot=snapshot,context_is_current=current,persist=persist,
            independent_points104=independent_points104,point_tracks104=deps.point_tracks104,
            point_turn107=deps.point_turn107,point_read107=deps.point_read107,
            begin_terminal107=deps.begin_terminal107,
            cookie107=deps.cookie107,reason107=deps.reason107,priority107=Lane.priority107,
            needs_priority107=Lane.needs_priority107,
            post_stamp109=deps.post_stamp109,
            allocation_current104=deps.allocation_current104,begin_allocation104=deps.begin_allocation104,
            persist_allocation104=persist_allocation104,
            combined_wallets=deps.combined_wallets,call_method=deps.call_method,
            fodder_receipt_current90=fodder_receipt_current90,offer_earned90=deps.offer_earned90,
            terminal_current91=terminal_current91,terminal_persist91=terminal_persist91,
            terminal_only91=type(options)=='table' and options.terminal_only91==true,
            terminal_read91=function(valid,producer,scope_valid92)return Lane.wrap_fodder_read91(mod,valid,producer,scope_valid92)end,
            refresh_after_mutation=deps.refresh_after_mutation,
            get_mastery=deps.get_mastery,
            current_character_id=deps.current_character_id,
            catalog_for=catalog_for, mastery_catalog_for=mastery_catalog_for,
            resolve_targets=resolve_targets,
            resolve_blessing_targets=resolve_blessing_targets,
            has_blessing_profile=has_blessing_profile,
            provisional_profile43=provisional_profile43,priority_unverified106=priority_unverified106,
            policy=Policy, mastery_policy=MasteryPolicy, economy=economy,
            reserve_floor=FLOOR_MASTERY,max_operations=independent_points104 and 4 or MAX_MASTERY_WRITES,
            allocation_only=not fodder_only, fodder_only=fodder_only,
            progression_current60=type(options)=='table' and options.progression_current60 or nil,
            global_scan60=deps.global_scan60,ordinary_offer60=deps.ordinary_offer60,owner_wallets62=deps.owner_wallets62,
            owned_quote61=deps.owned_quote61,qualified_marks61=deps.qualified_marks61,
            execute_owned61=deps.execute_owned61,execute_replacement61=deps.execute_replacement61,
            normal_cycle_id=type(options)=='table' and options.normal_cycle_id or nil,
            selected_only64=type(options)=='table' and options.selected_only64==true})
    end
    if fodder_only then
        -- The owned-weapon, curio and free-point phases have already settled.
        -- This lane operates only on freshly purchased, verified Mastery fodder.
        return mastery_lane():next(function(mastery)
            return {writes=mastery and mastery.writes or 0,
                fodder=mastery and mastery.fodder or 0,
                deferred=mastery and mastery.deferred or 0,
                next_stage=mastery and mastery.next_stage,
                more_work=mastery and mastery.more_work==true,
                batch_exhausted=mastery and mastery.batch_exhausted==true,
                blocked=mastery and mastery.blocked or false,
                reason=mastery and mastery.reason,
                global_progress=mastery and mastery.global_progress or 0,
                partial_power_admission67=mastery and mastery.partial_power_admission67==true,
                fodder_only=true}
        end)
    end
    if points_only then
        -- Called immediately after Curio maintenance, independent of the
        -- GodRoll Auto-Empower toggle. NO Brunt, rarity or physical-gear POST.
        return mastery_lane():next(function(mastery)
            return {writes=mastery and mastery.writes or 0,
                unlocks=mastery and mastery.unlocks or 0,
                dispatches109=mastery and mastery.dispatches109 or 0,
                reconciled109=mastery and mastery.reconciled109 or 0,
                observed109=mastery and mastery.observed109 or 0,
                interrupted=mastery and mastery.interrupted or false,
                action_due108=mastery and mastery.action_due108,
                tail124=mastery and mastery.tail124,
                more_work=mastery and mastery.more_work==true,
                blocked=mastery and mastery.blocked or false,
                reason=mastery and mastery.reason or nil,
                points_only=true}
        end)
    end
    -- HOTFIX126: Curio already runs ahead of this weapon stage. Allocate
    -- already-earned Mastery points BEFORE Mk reversal, 2+2 crafting and
    -- weapon empowerment: none of those physical-item operations is a
    -- prerequisite for a free blessing unlock.
    return mastery_lane():next(function(mastery)
        counts.mastery_posts=mastery and mastery.writes or 0
        if not current() then
            return {blocked=true,reason='context_changed_after_mastery',
                    mastery_posts=counts.mastery_posts}
        end
        return reverse_changed_marks():next(function(reversed)
            if not reversed then return {blocked=true,reason='mk_reversal_unconfirmed'} end
            return run_entries()
        end)
    end):next(function(first)
        if first and first.blocked and first~=counts then return first end
        -- Retry unfinished Mastery on the NEXT pass after refreshing backend
        -- state. Never post again on an ambiguous or stale sticker book.
        if not persist() then return {blocked=true,reason='ledger_persist_failure'} end
        log(mod,string.format('items=%d configured=%d trait_POST=%d mastery_POST=%d deferred=%d',
            counts.items,counts.matched,counts.trait_posts,counts.mastery_posts,counts.deferred))
        log(mod,string.format('STATUS31 completed=%d not_applicable=%d not_actionable=%d actionable_pending=%d uncertain=%d missing_data=%d protected=%d failed=%d',
            counts.completed_count,counts.not_applicable_count,counts.not_actionable_count,
            counts.actionable_pending_count,counts.uncertain_transaction_count,
            counts.missing_required_data_count,counts.protected_count,counts.failed_count))
        Lane.last_report31=counts
        return counts
    end):catch(function(error)
        log(mod,'pass aborted safely: '..tostring(error))
        return {blocked=true,reason='unhandled_pipeline_error'}
    end)
end

Lane._test={canonical=canonical,resolve_targets=resolve_targets,read_book_status=read_book_status,
    full_target_key=full_target_key,resolve_blessing_targets=resolve_blessing_targets,LEDGER_KEY=LEDGER_KEY,
    FLOOR_TRAITS=FLOOR_TRAITS,FLOOR_MASTERY=FLOOR_MASTERY}
return Lane
