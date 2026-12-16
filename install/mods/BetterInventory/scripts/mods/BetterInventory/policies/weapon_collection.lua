local GodrollStore = {}
local Acquisition=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/policies/weapon_acquisition")

local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
local Mastery = require("scripts/utilities/mastery")
local WEAPON_ITEM_TYPES = {
	WEAPON_MELEE = true,
	WEAPON_RANGED = true,
}
local function god_stat_checker()
	local resolver = get_mod

	if type(resolver) ~= "function" then
		return
	end

	local success, checker = pcall(resolver, "god_stat_checker")

	if not success or type(checker) ~= "table" or type(checker.get_verdict_for_archetype) ~= "function" then
		return
	end

	return checker
end

local function weapon_family(item_or_template)
	local template = type(item_or_template) == "table" and item_or_template.weapon_template or item_or_template

	if type(template) ~= "string" or template == "" then
		return
	end

	return (string.gsub(template, "_m%d+$", ""))
end

local function verdict_for_archetype(item, archetype,strict_inventory98)
	if not item or not WEAPON_ITEM_TYPES[item.item_type] or not item.weapon_template then
		return
	end

	local checker = god_stat_checker()

	if not checker then
		return
	end

	local success, verdict = pcall(checker.get_verdict_for_archetype, item, archetype,strict_inventory98)

	if not success then return nil,'GRADER_EXCEPTION100' end
    if type(verdict) ~= 'table' then return nil,'NATIVE_GRADE_RULE_OR_PREVIEW_UNKNOWN100' end
	-- New source-qualified preferences are not a destructive grading policy.
	-- Only the exact nominal first preference is admitted to automation;
	-- alternates, anomalies, near misses and unknown previews remain keepers.
	if verdict.source_rule36 == true and (verdict.strict_native_shape36 ~= true
		or verdict.status ~= "god" or verdict.matched_index ~= 1) then return nil,'PROVISIONAL_GRADE_NOT_DISPOSABLE100' end

	return verdict
end
local function bestdump_verdict(item, archetype)
	local verdict = verdict_for_archetype(item, archetype)

	if verdict and verdict.status == "god" and verdict.matched_index == 1 then
		return verdict
	end
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then
		return 0
	end

	local success, level = pcall(Items.expertise_level, item, true)
	level = success and tonumber(level) or nil

	return level and math.floor(level + 0.5) or 0
end

local function localized_weapon_name(item)
	local localization_id = item and (item.display_name or item.name)

	if type(localization_id) == "string" and localization_id ~= "" and type(Localize) == "function" then
		local success, value = pcall(Localize, localization_id)

		if success and type(value) == "string" and value ~= "" and not string.find(value, "<", 1, true) then
			return value
		end
	end

	return item and item.weapon_template or "?"
end

local function stat_schema36(template)
    local def=WeaponTemplates[template]
    if not def or type(def.base_stats)~='table' then return nil end
    local by_name,count={},0
    for key,stat in pairs(def.base_stats) do
        local display=type(stat)=='table' and stat.display_name
        if type(key)~='string' or type(display)~='string' or display=='' or by_name[display] then return nil end
        by_name[display]=key;count=count+1
    end
    return count==5 and by_name or nil
end
function GodrollStore.exact_instance_stats98(item)
    if type(item)~='table' or not WEAPON_ITEM_TYPES[item.item_type]
        or rawget(item,'__temp_overrides')~=nil or rawget(item,'__is_preview_item')==true then return nil end
    local gear=rawget(item,'__gear')
    local instance=type(gear)=='table' and gear.masterDataInstance
    local overrides=type(instance)=='table' and instance.overrides
    local stats=type(overrides)=='table' and overrides.base_stats
    local actual=item.base_stats
    local schema=stat_schema36(item.weapon_template)
    if not schema or type(stats)~='table' or #stats~=5 or type(actual)~='table' or #actual~=5 then return nil end
    local keys={};for _,key in pairs(schema) do keys[key]=true end
    local values,count={},0
    for index,row in pairs(stats) do
        local name=type(row)=='table' and row.name
        local value=type(row)=='table' and row.value
        if type(index)~='number' or index%1~=0 or index<1 or index>5 or not keys[name]
            or values[name]~=nil or type(value)~='number' or not (value>=0 and value<=1) then return nil end
        values[name]=value;count=count+1
    end
    if count~=5 then return nil end
    count=0
    for index,row in pairs(actual) do
        local name=type(row)=='table' and row.name
        if type(index)~='number' or index%1~=0 or index<1 or index>5 or values[name]==nil
            or row.value~=values[name] then return nil end
        values[name]=nil;count=count+1
    end
    return count==5 and next(values)==nil
end
function GodrollStore.exact_power98(item)
    if not GodrollStore.exact_instance_stats98(item) then return nil end
    local ok,power=pcall(Items.expertise_level,item,true,false)
    power=ok and tonumber(power) or nil
    if not power or not (power>=0 and power<math.huge) or power%1~=0 then return nil end
    return power
end
local function compatible_stats36(source,target)
    local a,b=stat_schema36(source),stat_schema36(target)
    if not a or not b then return nil end
    for display in pairs(a) do if not b[display] then return false end end
    return true
end
local function projected_item36(item,target)
    if type(item)~='table' or type(target)~='string' then return nil end
    if item.weapon_template==target then return item end
    local family,target_family=weapon_family(item.weapon_template),weapon_family(target)
    if not family or not target_family then return nil end
    if family~=target_family then return nil,false end
    local compatible=compatible_stats36(item.weapon_template,target)
    if compatible==false then return nil,false end
    if not compatible or type(item.base_stats)~='table' or #item.base_stats~=5 then return nil end
    local source=WeaponTemplates[item.weapon_template].base_stats
    local dest=stat_schema36(target)
    local stats,seen={},{}
    for i,stat in ipairs(item.base_stats) do
        local key=type(stat)=='table' and stat.name
        local display=key and source[key] and source[key].display_name
        local new_key=display and dest[display]
        local value=type(stat)=='table' and tonumber(stat.value)
        if not new_key or seen[new_key] or not value or value~=value or value<0 or value>1 then return nil end
        local clone={};for k,v in pairs(stat) do clone[k]=v end
        clone.name=new_key;stats[i]=clone;seen[new_key]=true
    end
    return setmetatable({weapon_template=target,base_stats=stats},{__index=item})
end
local function projected_bestdump(item, archetype, target_template)
    local projected=projected_item36(item,target_template)
    return projected and bestdump_verdict(projected,archetype) or nil
end
local function non_godroll_quality(item, archetype,qualified98)
    local verdict
    if qualified98~=nil then verdict=type(qualified98)=='table' and qualified98 or nil
    else verdict=verdict_for_archetype(item,archetype) end
    if not verdict or verdict.status=='god' or verdict.status=='god_alt' or verdict.better_mark~=nil then
		return nil
	end

	return {
		below_count = tonumber(verdict.below_count) or 99,
		item_level = item_level(item),
		lowest_value = tonumber(verdict.lowest_value) or 0,
		rating = tonumber(verdict.rating) or 0,
		spread_ok = verdict.spread_ok == true and 1 or 0,
		tied_count = tonumber(verdict.tied_count) or 99,
	}
end

local function quality_better(left, right)
	if not left then return false end
	if not right then return true end
	if left.spread_ok ~= right.spread_ok then return left.spread_ok > right.spread_ok end
	if left.below_count ~= right.below_count then return left.below_count < right.below_count end
	if left.tied_count ~= right.tied_count then return left.tied_count < right.tied_count end
	if left.rating ~= right.rating then return left.rating > right.rating end
	if left.lowest_value ~= right.lowest_value then return left.lowest_value > right.lowest_value end
	return left.item_level > right.item_level
end

GodrollStore.quality_better=quality_better
function GodrollStore.allowed(item,profile)
    local arch=profile.archetype
    local function contains(list,value)
        if list==nil or type(list)=="table" and not next(list) then return true end
        for k,v in pairs(list) do if v==value or (k==value and v==true) then return true end end
        return false
    end
    return arch and contains(item.archetypes,arch.name) and contains(item.breeds,arch.breed)
end

function GodrollStore.marks(track,profile)
    local out={}
    if not track then return out,false end
    local ok,marks=pcall(Mastery.get_all_mastery_marks,track)
    if ok and type(marks)=="table" then
        for _,mark in ipairs(marks) do
            local native=mark.item
            local template=native and (native.weapon_template or native.weapon_progression_template)
            if mark.unlocked and template and native.name and native.parent_pattern==track.mastery_id
                and GodrollStore.allowed(native,profile) and (native.characterLevel or 0)<=(profile.current_level or 0) then
                out[template]=native.name
            end
        end
    end
    return out,ok and type(marks)=="table"
end

function GodrollStore.grade(e,marks,inventory)
    local item=e.item
    local v=verdict_for_archetype(item,e.archetype,inventory)
    e.verdict=v
    e.template=item.weapon_template
    e.pattern=item.parent_pattern
    e.strict=v and v.status=="god" and v.matched_index==1 or false
    e.alternative=v and (v.status=="god_alt" or v.status=="god" and not e.strict) or false
    e.projected=v and v.better_mark~=nil or false
    e.targets={}
    for target,id in pairs(marks or {}) do
        if target~=e.template and projected_bestdump(item,e.archetype,target) then
            e.targets[target]=id
            e.projected=true
        end
    end
    e.protected=e.strict or e.alternative or e.projected
    e.ordinary=v and v.status=="not_god" and not e.protected and not v.source_rule36 or false
    if inventory and not GodrollStore.exact_instance_stats98(item) then e.ordinary=false end
    if e.ordinary then e.quality=non_godroll_quality(item,e.archetype,v) end
    return e
end
GodrollStore.name=localized_weapon_name
GodrollStore.project=projected_item36
GodrollStore.family=weapon_family
local function rank(e)
    return e.strict and 4 or e.alternative and 3 or e.projected and 2 or e.ordinary and 1 or 0
end
local function better(a,b)
    if not b then return true end
    if rank(a)~=rank(b) then return rank(a)>rank(b) end
    if a.quality and b.quality then
        if quality_better(a.quality,b.quality) then return true end
        if quality_better(b.quality,a.quality) then return false end
    end
    if a.strict and b.strict then
        local x,y=Acquisition.entry_cost46(a),Acquisition.entry_cost46(b)
        local d=x and y and Acquisition.compare_costs43(x,y,true,a.priority,a.wallet,a.floor)
        if d and d~=0 then return d<0 end
    end
    if a.power~=b.power then return (a.power or -1)>(b.power or -1) end
    if a.rarity~=b.rarity then return a.rarity>b.rarity end
    if a.equipped~=b.equipped then return a.equipped end
    return a.gear_id<b.gear_id
end
-- Only currently materialized marks count as coverage. A matching
-- reserves one distinct donor per vacant native mark until readback.
function GodrollStore.assign(group)
    local best,occupied,moves,pinned={},{},{},{}
    group.reserved=nil
    for _,e in ipairs(group.items) do
        e.keeper,e.move,e.mark_id,e.disposable,e.surplus=false,nil,nil,false,false
        e.intended,e.migration_pending=nil,nil
        local k=e.template
        if better(e,best[k]) then best[k]=e end
    end
    -- A confirmed purchase may be better than the existing source keeper.
    -- Use that physical copy for its intended mark only if the source stays covered.
    for _,e in ipairs(group.items) do
        local receipt=e.purchase
        local dest=receipt and receipt.target_template68
        if dest and dest~=e.template and receipt.source_template68==e.template and e.targets[dest] and not pinned[e] and not e.shared then
            local prior
            for _,other in ipairs(group.items) do
                if other~=e and other.template==e.template and other.strict and not other.pending and not other.intended
                    and better(other,prior) then prior=other end
            end
            if prior or not e.strict then
                local incumbent=best[dest]
                if not incumbent or not incumbent.strict or receipt.replaces==incumbent.gear_id
                    and e.power and e.power>=300 and e.power>(incumbent.power or math.huge)
                    and GodrollStore.preserves(incumbent.item,e.item) then
                    if e.locked then
                        group.reserved=group.reserved or {}
                        group.reserved[dest]=true
                    elseif not moves[dest] then
                        if prior then best[e.template]=prior pinned[prior]=true end
                        moves[dest]=e
                        e.intended=dest
                    end
                end
            end
        end
    end
    for template,e in pairs(best) do
        e.keeper=true
        if e.strict then occupied[template]=e end
    end
    group.best,group.occupied=best,occupied
    local function assign(e,seen)
        local keys={}
        for k in pairs(e.targets) do
            if not occupied[k] and not seen[k] then keys[#keys+1]=k end
        end
        table.sort(keys)
        for _,target in ipairs(keys) do
            seen[target]=true
            local prior=moves[target]
            if not prior or not prior.intended and assign(prior,seen) then
                moves[target]=e
                return true
            end
        end
    end
    for _,e in ipairs(group.items) do
        if not e.intended and not pinned[e] and not e.locked and not e.shared and (not e.keeper or not e.strict and not e.alternative) then
            assign(e,{})
        end
    end
    group.moves=moves
    for target,e in pairs(moves) do
        e.move=target
        e.mark_id=e.targets[target]
        if occupied[target] then occupied[target].migration_pending=true end
    end
    for _,e in ipairs(group.items) do
        local k=best[e.template]
        e.replacement=k~=e and k or nil
        local covered=e.replacement and not k.pending and not k.move and not k.migration_pending
            and k.power and e.power and not e.move and not e.shared and not e.pending
        if covered and e.ordinary then
            -- Native eligibility applies to the donor, not to the keeper's
            -- Empower threshold. Retain the best ordinary copy in a gap.
            e.surplus=k.strict or k.alternative or k.ordinary and k.quality~=nil
        elseif covered and e.protected and k.strict and not k.shared and not e.locked
            and group.marks_known and not group.unknown and next(moves)==nil
            and k.power>=e.power and k.rarity>=e.rarity and GodrollStore.preserves(e.item,k.item) then
            local complete=true
            for template in pairs(group.marks) do
                local kept=occupied[template]
                if not kept or kept.pending or kept.shared then complete=false break end
            end
            -- No projected or alternative donor is lost while it can fill a hole.
            e.disposable=complete and (e.strict or e.alternative or next(e.targets)~=nil)
        end
    end
end

function GodrollStore.choose(c,group)
    local occupied=group and group.occupied or {}
    local moves=group and group.moves or {}
    local reserved=group and group.reserved or {}
    local t=c.weapon_template
    local targets={}
    if c.strict then targets[#targets+1]=t end
    local alternatives={}
    for k in pairs(c.targets or {}) do alternatives[#alternatives+1]=k end
    table.sort(alternatives)
    for _,k in ipairs(alternatives) do targets[#targets+1]=k end
    local function select_target(k,prior)
        c.projected_target37=k~=t
        c.replacement_target_template=k
        c.acquisition_reason=prior and "smart_replacement" or "missing_mk"
        c.replaces=prior and prior.gear_id
        return true
    end
    for _,k in ipairs(targets) do
        if not occupied[k] and not moves[k] and not reserved[k] then return select_target(k) end
    end
    if not group or not c.item_level or c.item_level<300 or not group.marks_known then return false end
    for k in pairs(group.marks) do if not occupied[k] then return false end end
    for _,k in ipairs(targets) do
        local prior=occupied[k]
        if prior and not moves[k] and not reserved[k] and not prior.pending and not prior.shared and not prior.migration_pending
            and not prior.unavailable and prior.power and prior.power<500 and c.item_level>prior.power
            and c.rarity and c.rarity>=prior.rarity and GodrollStore.preserves(prior.item,c.item) then
            local projected=projected_item36(c.item,k)
            if projected then
                local q=Acquisition.evaluate_acquisition(prior.item,projected,c.price,c.currency,{template=k})
                if q.ok then return select_target(k,prior) end
            end
        end
    end
    return false
end
function GodrollStore.preserves(old,new)
    for _,kind in ipairs({"traits","perks"}) do
        for _,a in ipairs(old[kind] or {}) do
            if (a.rarity or 0)>=4 then
                local found=false
                for _,b in ipairs(new[kind] or {}) do if a.id==b.id and b.rarity and b.rarity>=a.rarity then found=true end end
                if not found then return false end
            end
        end
    end
    return true
end
return GodrollStore
