local mod = get_mod("DT13Compat")

-- B18 HOTFIX6: normalize read-only observer arguments, never the native call.
local shot_notes6 = {}
local function shot_note6(class,reason)
    local key=class..":"..reason
    if not shot_notes6[key] then
        shot_notes6[key]=true
        mod:info("SMARTSHOT_HOTFIX6 class=%s layout=%s",class,reason)
    end
end
local function shot_finite6(v)
    return type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function shot_vector6(lib,v)
    if v==nil or type(v)=="number" or not lib or type(lib.is_valid)~="function" then return false end
    local ok,valid=pcall(lib.is_valid,v)
    return ok and valid==true
end
local shot_config_fields6={ActionShootHitScan="hit_scan_template",ActionShootProjectile="projectile",ActionShootPellets="shotshell",ActionShootFlamerGas="flamer_gas_template",ActionShootFlamerGasBurst="flamer_gas_template",ActionShootBeam="beam_template"}
local function shot_config_read6(class,action,config)
    local field=shot_config_fields6[class]
    if not field or type(config)~="table" or type(action)~="table" then return false end
    local special=action._inventory_slot_component and action._inventory_slot_component.special_active
    local supports_special=class=="ActionShootPellets" or class=="ActionShootFlamerGas" or class=="ActionShootFlamerGasBurst"
    local template=supports_special and special and config[field.."_special"] or config[field]
    if type(template)~="table" then return false end
    -- If the current native selected list is visible, require exact identity.
    -- Do not call a native mutator or infer a configuration from the weapon name.
    local component=action._action_shoot_component
    local index=component and component.current_fire_config
    local list=special and action._fire_special_configurations or action._base_fire_configurations
    if type(list)=="table" and shot_finite6(index) and list[index]~=config then return false end
    return true
end
local function shot_config6(class,action,config)
    local ok,valid=pcall(shot_config_read6,class,action,config)
    return ok and valid==true
end
function mod.shot_arguments6(class,action,a,b,c,d,e,f,g,h,...)
    if not shot_config_fields6[class] then return nil end
    local pos,rot,power,charge,t,config,dt,layout
    if shot_finite6(a) and shot_finite6(b) and a>=0 then
        pos,rot,power,charge,t,config,dt=c,d,e,f,b,g,a
        -- All six concrete signatures are now confirmed by the pinned 1.14 source.
        layout="NATIVE_SOURCE_QUALIFIED_LAYOUT_14"
    elseif shot_finite6(c) and shot_finite6(d) and shot_finite6(e) then
        pos,rot,power,charge,t,config=a,b,c,d,e,f
        layout="LEGACY_LAYOUT_13"
    end
    -- Engine validators check actual Vector3/Quaternion values. No arbitrary
    -- userdata acceptance and no Quaternion.forward probe on scalar values.
    if not layout or not shot_finite6(t) or not shot_finite6(power) or not shot_finite6(charge)
        or not shot_vector6(Vector3,pos) or not shot_vector6(Quaternion,rot)
        or not shot_config6(class,action,config) then
        shot_note6(class,"UNKNOWN_LAYOUT")
        return nil
    end
    shot_note6(class,layout)
    return {position=pos,rotation=rot,power=power,charge=charge,t=t,dt=dt,config=config,layout=layout}
end
-- 1.14 _process_hits(self, power_level, t, fire_config) remains distinct from _shoot.
function mod.pellet_completion6(action,power,t,config)
    if shot_finite6(power) and shot_finite6(t) and shot_config6("ActionShootPellets",action,config) then
        return config
    end
    shot_note6("ActionShootPellets","UNKNOWN_PROCESS_HITS_LAYOUT")
    return nil
end

-- B18 HOTFIX5: read the current native SmartTag identity, not a local tag model.
-- Status is independent of the returned ID. nil alone is never an admission.
-- Only scalar diagnostics/failure classifications survive a call; weak keys
-- cannot keep a retired system or native function alive.
local tag_caps5 = setmetatable({}, {__mode="k"})
local tag_context5 = setmetatable({}, {__mode="v"})
local tag_diagnostics5 = {}
local function tag_note5(reason)
    if tag_diagnostics5[reason] then return end
    tag_diagnostics5[reason] = true
    mod:info("SMARTTAG_HOTFIX5 read=%s", reason)
end
local function tag_context_reset5(state, manager)
    if tag_context5.state ~= state or tag_context5.manager ~= manager then
        tag_caps5 = setmetatable({}, {__mode="k"})
        tag_context5.state, tag_context5.manager = state, manager
        tag_diagnostics5 = {}
    end
end
local function tag_read_call5(obj, method, ...)
    if obj == nil then return false, nil, "MISSING_OBJECT" end
    local kind = type(obj)
    if kind ~= "table" and kind ~= "userdata" then return false, nil, "INVALID_OBJECT" end
    local ok, f = pcall(function() return obj[method] end)
    if not ok then return false, nil, "READ_FAILED" end
    if type(f) ~= "function" then return false, nil, "MISSING_METHOD" end
    local called, value = pcall(f, obj, ...)
    if not called then return false, nil, "READ_FAILED" end
    return true, value
end
local function tag_system5()
    local state = Managers and Managers.state
    local manager = state and state.extension
    tag_context_reset5(state, manager)
    local ok, sys = tag_read_call5(manager, "system", "smart_tag_system")
    if not ok or type(sys) ~= "table" then tag_note5("MISSING_SYSTEM"); return nil end
    return sys
end
local function tag_unit_valid5(unit)
    if unit == nil or not ALIVE or not ALIVE[unit] then return false end
    if not Unit or type(Unit.alive) ~= "function" then return false end
    local ok, alive = pcall(Unit.alive, unit)
    return ok and alive == true
end
local function tag_id_valid5(id)
    return type(id) == "number" and id == id and id >= 0 and id < math.huge and id % 1 == 0
end
local function tag_extension5(unit)
    if not tag_unit_valid5(unit) or not ScriptUnit or type(ScriptUnit.has_extension) ~= "function" then return nil end
    local ok, ext = pcall(ScriptUnit.has_extension, unit, "smart_tag_system")
    if ok then return ext end
end
local function capability_read5(sys, obj, method, ...)
    if obj == nil then return false, nil, "MISSING_OBJECT" end
    local caps = tag_caps5[sys]
    if not caps then caps = {}; tag_caps5[sys] = caps end
    local ok, f = pcall(function() return obj[method] end)
    if not ok then return false, nil, "READ_FAILED" end
    if type(f) ~= "function" then return false, nil, "MISSING_METHOD" end
    -- Cache only the fact that a method failed, not tag IDs or native handles.
    -- Weak function keys allow capability recovery on replacement.
    local failed = caps[method]
    if failed and failed[f] then return false, nil, "READ_FAILED" end
    local called, value = pcall(f, obj, ...)
    if not called then
        if not failed then failed = setmetatable({}, {__mode="k"}); caps[method] = failed end
        failed[f] = true
        return false, nil, "READ_FAILED"
    end
    return true, value
end
local function system_read5(sys, method, ...)
    return capability_read5(sys, sys, method, ...)
end
local function tag_by_id5(sys, id)
    if not tag_id_valid5(id) or sys == nil or sys ~= tag_system5() then return "UNKNOWN", nil, "RETIRED_OR_INVALID_ID" end
    local ok, tag, reason = system_read5(sys, "tag_by_id", id)
    if not ok then tag_note5("TAG_OBJECT_"..reason); return "UNKNOWN", nil, reason end
    if tag == nil then return "EMPTY" end
    local id_ok, actual_id = capability_read5(sys, tag, "id")
    if not id_ok then return "UNKNOWN", nil, "OBJECT_ID_UNAVAILABLE" end
    if actual_id ~= id then tag_note5("CONFLICTING_TAG_ID"); return "UNKNOWN", nil, "CONFLICTING_TAG_ID" end
    return "TAGGED", tag
end
-- 1.14 returns a dense array of IDs. Validate the entire native list before
-- exposing any member. No arbitrary first tag and no mutable native list escapes.
function mod.smarttag_list31(unit, expected_system)
    if not tag_unit_valid5(unit) then return "INVALID_UNIT" end
    local sys = tag_system5()
    if not sys or expected_system and expected_system ~= sys then return "UNKNOWN", nil, "RETIRED_OR_MISSING_SYSTEM" end
    local ext = tag_extension5(unit)
    if not ext then return "UNKNOWN", nil, "MISSING_EXTENSION" end
    local ok, ids, reason = system_read5(sys, "unit_tag_ids", unit)
    local ext_ok, ext_ids, ext_reason = capability_read5(sys, ext, "tag_ids")
    if not ok or not ext_ok or type(ids) ~= "table" or ids ~= ext_ids then
        tag_note5("PLURAL_"..tostring(reason or ext_reason or "CONFLICT"))
        return "UNKNOWN", nil, "PLURAL_LIST_UNAVAILABLE"
    end
    local entries, seen, count = {}, {}, 0
    for k,id in pairs(ids) do
        if not tag_id_valid5(k) or k < 1 or k > 128 or not tag_id_valid5(id) or seen[id] then
            return "UNKNOWN", nil, "INVALID_PLURAL_LIST"
        end
        count = count + 1
        seen[id] = true
    end
    for i=1,count do
        local id=ids[i]
        if id==nil then return "UNKNOWN", nil, "SPARSE_PLURAL_LIST" end
        local status,tag=tag_by_id5(sys,id)
        if status~="TAGGED" then return "UNKNOWN",nil,"UNREGISTERED_NATIVE_ID" end
        local target_ok,target=capability_read5(sys,tag,"target_unit")
        if not target_ok or target~=unit then return "UNKNOWN",nil,"CONFLICTING_TAG_TARGET" end
        entries[i]={id=id,tag=tag}
    end
    return count==0 and "EMPTY" or "TAGGED",entries
end
function mod.smarttag_presence31(unit, expected_system)
    local status=mod.smarttag_list31(unit,expected_system)
    return status
end
function mod.smarttag_exact31(unit, expected_system, id)
    if not tag_id_valid5(id) then return "UNKNOWN" end
    local status,entries=mod.smarttag_list31(unit,expected_system)
    if status=="TAGGED" then
        for i=1,#entries do if entries[i].id==id then return "TAGGED",id,entries[i].tag end end
        return "EMPTY"
    end
    return status
end
function mod.smarttag_read5(unit, expected_system)
    local status, entries, reason=mod.smarttag_list31(unit,expected_system)
    if status~="TAGGED" then return status,nil,nil,reason end
    if #entries~=1 then return "UNKNOWN",nil,nil,"MULTIPLE_NATIVE_TAGS" end
    return "TAGGED",entries[1].id,entries[1].tag
end
function mod.smarttag_details5(tag)
    local sys = tag_system5()
    if not sys then return false end
    local owner_ok, owner = capability_read5(sys, tag, "tagger_unit")
    local template_ok, template = capability_read5(sys, tag, "template")
    if not owner_ok or not template_ok or type(template) ~= "table" or type(template.name) ~= "string"
        or owner ~= nil and not tag_unit_valid5(owner) then return false end
    return true, owner, template
end
function mod.smarttag_match33(unit,expected_system,owner,template_name,optional_id)
    if not tag_unit_valid5(owner) or type(template_name)~="string" then return "UNKNOWN" end
    if optional_id~=nil and not tag_id_valid5(optional_id) then return "UNKNOWN" end
    local status,entries=mod.smarttag_list31(unit,expected_system)
    if status~="TAGGED" then return status end
    local match
    for i=1,#entries do
        local entry=entries[i]
        if optional_id==nil or entry.id==optional_id then
            local known,tagger,template=mod.smarttag_details5(entry.tag)
            if not known then return "UNKNOWN" end
            if tagger==owner and template.name==template_name then
                if match then return "UNKNOWN",nil,nil,"AMBIGUOUS_OWNER_TEMPLATE" end
                match=entry
            end
        end
    end
    if match then return "TAGGED",match.id,match.tag end
    return "EMPTY"
end
mod.smarttag_system5 = tag_system5
mod.smarttag_by_id5 = tag_by_id5
-- Explicit reader allowlist: this shared compatibility API cannot place or
-- cancel a tag, even if a caller accidentally requests a writer by name.
local tag_readers5 = {id=true, target_unit=true, tagger_unit=true, tagger_player=true,
    template=true, contextual_tag_template=true, display_name=true, owned_tag_ids=true,
    is_cancelable=true, can_add_tag=true, replies=true, replied_tag_ids=true}
function mod.smarttag_call5(obj, method, ...)
    if not tag_readers5[method] then return false, nil, "NOT_READ_ONLY" end
    local sys = tag_system5()
    if not sys then return false, nil, "MISSING_SYSTEM" end
    return capability_read5(sys, obj, method, ...)
end
mod.smarttag_extension5 = tag_extension5

-- A decision-local copy of the exact native membership, owners and replies.
-- The native list is never mutated. An incomplete read is not an empty set.
function mod.smarttag_snapshot35(unit, expected_system)
    local status,entries=mod.smarttag_list31(unit,expected_system)
    if status~="EMPTY" and status~="TAGGED" then return nil end
    local snapshot={count=#entries,by_id={}}
    for i=1,#entries do
        local entry=entries[i]
        local known,owner,template=mod.smarttag_details5(entry.tag)
        local reply_known,replies=mod.smarttag_call5(entry.tag,"replies")
        if not known or not reply_known or type(replies)~="table" then return nil end
        local copy,n={},0
        for replier,reply in pairs(replies) do
            n=n+1
            if n>128 or not tag_unit_valid5(replier) or type(reply)~="table" or type(reply.name)~="string" then return nil end
            copy[replier]=reply.name
        end
        snapshot.by_id[entry.id]={owner=owner,template=template.name,group=template.group,marker=template.marker_type,
            replies=copy,reply_count=n,tag=entry.tag}
    end
    return snapshot
end
function mod.smarttag_same35(unit, expected_system, before)
    if type(before)~="table" then return false end
    local after=mod.smarttag_snapshot35(unit,expected_system)
    if not after or after.count~=before.count then return false end
    for id,row in pairs(before.by_id) do
        local a=after.by_id[id]
        if not a or a.tag~=row.tag or a.owner~=row.owner or a.template~=row.template or a.group~=row.group
            or a.reply_count~=row.reply_count then return false end
        for replier,reply in pairs(row.replies) do if a.replies[replier]~=reply then return false end end
    end
    return true
end
-- Exact requested identity must be newly registered relative to the baseline.
-- Multiple matching new tags are ambiguous; never select the first ID.
-- Native group eviction is owner-wide, not limited to the selected target.
-- Automatic companion commands may use an empty group, never evict a manual tag.
function mod.smarttag_group_room35(owner, expected_system, template)
    if type(template)~="table" or type(template.group)~="string" then return false end
    local settings=require("scripts/settings/smart_tag/smart_tag_settings")
    local group=settings.groups[template.group]
    local limit=group and group.limit
    if type(limit)~="number" or limit<1 or limit%1~=0 then return false end
    if mod.smarttag_system5()~=expected_system then return false end
    local ext=mod.smarttag_extension5(owner)
    local known,ids=mod.smarttag_call5(ext,"owned_tag_ids")
    if not known or type(ids)~="table" then return false end
    local count,n,seen=0,0,{}
    for key,id in pairs(ids) do
        if not tag_id_valid5(key) or key<1 or key>128 or not tag_id_valid5(id) or seen[id] then return false end
        seen[id]=true;n=n+1
        local status,tag=mod.smarttag_by_id5(expected_system,id)
        if status~="TAGGED" then return false end
        local ok,tagger,actual=mod.smarttag_details5(tag)
        if not ok or tagger~=owner then return false end
        if actual.group==template.group then count=count+1 end
    end
    if n~=#ids then return false end
    for k=1,n do if ids[k]==nil then return false end end
    return count<limit
end
-- Common read-only admission for existing ordinary support/loot ping owners.
function mod.smarttag_context_admit35(owner,target,expected_system,double_tag)
    local before=mod.smarttag_snapshot35(target,expected_system)
    local ext=mod.smarttag_extension5(target)
    local ok,template=mod.smarttag_call5(ext,"contextual_tag_template",owner,double_tag==true)
    local cap_known,capacity=mod.smarttag_call5(ext,"can_add_tag")
    if not before or not ok or type(template)~="table" or not cap_known or capacity~=true then return false end
    for _,entry in pairs(before.by_id) do
        if not entry.owner or entry.template==template.name
            or entry.owner==owner and (entry.group=="double_tag"
                or template.disallowed_by_own_tags and template.disallowed_by_own_tags[entry.template]) then return false end
    end
    return mod.smarttag_group_room35(owner,expected_system,template)
        and mod.smarttag_same35(target,expected_system,before)
end
function mod.smarttag_new35(unit, expected_system, before, owner, template_name, optional_id)
    if type(before)~="table" then return "UNKNOWN" end
    local status,id,tag=mod.smarttag_match33(unit,expected_system,owner,template_name,optional_id)
    if status~="TAGGED" then return status end
    if before.by_id[id]~=nil then return "UNKNOWN" end
    return status,id,tag
end


-- Exact Darktide 1.13.4 UISettings item_type_localization_lookup inventory.
-- Preserve supplied mappings; never guess a localization key for an unknown type.
local native_types = {
    ARMS = "loc_item_type_arms",
    BODY_TATTOO = "loc_item_type_body_tattoo",
    BOON = "loc_item_type_boon",
    BUNDLE = "loc_item_type_bundle",
    CHARACTER_INSIGNIA = "loc_item_type_character_insignia",
    CHARACTER_TITLE = "loc_item_type_title",
    COMPANION_GEAR_FULL = "loc_inventory_title_slot_companion_gear_full_new",
    CRYPTIC_ARMS = "loc_item_type_cryptic_arms",
    CRYPTIC_LEGS = "loc_item_type_cryptic_legs",
    DEVICE = "loc_item_type_device",
    EMOTE = "loc_item_type_emote",
    END_OF_ROUND = "loc_item_type_end_of_round",
    EYE_COLOR = "loc_item_type_eye_color",
    FACE = "loc_item_type_face",
    FACE_HAIR = "loc_item_type_face_hair",
    FACE_MAKEUP = "loc_item_type_face_makeup",
    FACE_SCAR = "loc_item_type_face_scar",
    FACE_TATTOO = "loc_item_type_face_tattoo",
    GADGET = "loc_item_type_gadget",
    GEAR_EXTRA_COSMETIC = "loc_item_type_gear_extra_cosmetic",
    GEAR_HEAD = "loc_item_type_gear_head",
    GEAR_LOWERBODY = "loc_item_type_gear_lowerbody",
    GEAR_UPPERBODY = "loc_item_type_gear_upperbody",
    HAIR = "loc_item_type_hair",
    HAIR_COLOR = "loc_item_type_hair_color",
    LEGS = "loc_item_type_legs",
    LENS_COLOR = "loc_item_type_lens_color",
    LUGGABLE = "loc_item_type_luggable",
    METAL_COLOR = "loc_item_type_metal_color",
    PERK = "loc_item_type_perk",
    POCKETABLE = "loc_item_type_pocketable",
    PORTRAIT_FRAME = "loc_item_type_portrait_frame",
    SET = "loc_item_type_set",
    SKIN = "loc_item_type_skin",
    SKIN_COLOR = "loc_item_type_skin_color",
    TRAIT = "loc_item_type_trait",
    WEAPON_MELEE = "loc_item_type_weapon_melee",
    WEAPON_RANGED = "loc_item_type_weapon_ranged",
    WEAPON_SKIN = "loc_item_type_weapon_skin",
    WEAPON_TRINKET = "loc_item_type_trinket",
}
local ok, UISettings = pcall(require, "scripts/settings/ui/ui_settings")
if not ok or type(UISettings) ~= "table" then
    mod:error("1.13 UI compatibility: unable to load UiSettings: %s", tostring(UISettings))
    return
end
local lookup = UISettings.item_type_localization_lookup
if type(lookup) ~= "table" then
    mod:error("1.13 UI compatibility: item_type_localization_lookup is unavailable")
    return
end
local function valid_key(value)
    return type(value) == "string" and value ~= ""
end
local function ensure_lookup(t)
    if type(t) ~= "table" then return 0 end
    local added = 0
    for item_type, canonical in pairs(native_types) do
        if rawget(t, item_type) == nil then
            local existing = rawget(t, string.lower(item_type))
            rawset(t, item_type, valid_key(existing) and existing or canonical)
            added = added + 1
        end
    end
    return added
end
local added = ensure_lookup(lookup)
if added > 0 then mod:info("DT13Compat NEXT68.1: %d known native UI aliases installed", added) end

-- The feed captures the original lookup in a local. Keep it as well as a
-- subsequently replaced UiSettings lookup intact. Never install a catch-all
-- metatable that invents keys for unsupported item types.
local function ensure_current_item_lookup(item_type)
    local function ensure_item(t)
        if rawget(t, item_type) == nil then
            local existing = rawget(t, string.lower(item_type))
            rawset(t, item_type, valid_key(existing) and existing or native_types[item_type])
        end
    end
    ensure_item(lookup)
    local ok_new, current = pcall(require, "scripts/settings/ui/ui_settings")
    local active = ok_new and type(current) == "table" and current.item_type_localization_lookup
    if type(active) == "table" and active ~= lookup then ensure_item(active) end
    return type(active) == "table" and active or lookup
end

-- Explicit native family definitions bypass family(), which normally inserts tier.
-- Only titles with a demonstrated missing tier are admitted; additional families
-- require a verified native title contract (localization assets are not in source ZIP).
local missing_family_tiers = {
    loc_achievement_broker_enemies_hit_by_flash_grenade_name={id="broker_enemies_hit_by_flash_grenade_1",index=1},
    loc_achievement_broker_enemies_killed_by_missile_launcher_name={id="broker_enemies_killed_by_missile_launcher_1",index=1},
}
-- Native family() assigns tier from family_index. Preserve existing context,
-- do not modify the definition, translations, progress, rewards or other titles.
local ok_helper, helper = pcall(require, "scripts/managers/achievements/utility/achievement_ui_helper")
if ok_helper and type(helper) == "table" and type(helper.localized_title) == "function" then
    mod:hook(helper, "localized_title", function(func, definition, ...)
        local family=type(definition)=="table" and missing_family_tiers[definition.title]
        if family and (definition.id==nil or definition.id==family.id)
            and definition.family_index==family.index then
            local variables = definition.loc_title_variables
            if variables == nil or (type(variables) == "table" and variables.tier == nil) then
                local copy, context = {}, {}
                for key, value in pairs(definition) do copy[key] = value end
                for key, value in pairs(variables or {}) do context[key] = value end
                context.tier = definition.family_index
                copy.loc_title_variables = context
                return func(copy, ...)
            end
        end
        return func(definition, ...)
    end)
else
    mod:warning("DT13Compat NEXT68.1: achievement title helper unavailable")
end

-- Native Items.obtained_display_name resolves the achievement label only AFTER
-- an initial context-free Localize. Handle the known reward path before that
-- call; retain native output/description and never fabricate an achievement.
local items_ok,items=pcall(require,"scripts/utilities/items")
local source_ok,sources=pcall(require,"scripts/settings/item/item_source_settings")
if items_ok and source_ok and type(items)=="table" and type(sources)=="table"
    and type(items.obtained_display_name)=="function" and ok_helper and type(helper)=="table" then
    mod:hook(items,"obtained_display_name",function(func,item,...)
        local source=type(item)=="table" and sources[item.source]
        if not source or not source.is_achievement or not item.slots or not item.slots[1] then return func(item,...) end
        -- The native fallback also calls PlayerManager.local_player here.
        -- No reward description/completion is available before a live peer.
        local pm=Managers and Managers.player
        local connection=Managers and Managers.connection
        if not pm or pm.__deleted or type(pm._num_players)~="number" or pm._num_players<=0
            or not connection or connection.__deleted or type(connection.is_initialized)~="function"
            or type(pm.local_player_safe)~="function" or not Managers.achievements then return nil,nil end
        local ready,initialized=pcall(connection.is_initialized,connection)
        if not ready or initialized~=true then return nil,nil end
        local ok,player=pcall(pm.local_player_safe,pm,1)
        if not ok or not player or player.__deleted or player.remote then return nil,nil end
        if source.display_name~="loc_item_source_achievement" or type(helper.get_achievement_by_reward_item)~="function" then return func(item,...) end
        local achievement=helper.get_achievement_by_reward_item(item)
        if not achievement or not achievement.id then return func(item,...) end
        local label=helper.localized_title(achievement)
        if type(label)~="string" or label=="" then return func(item,...) end
        local optional_description
        if not Managers.achievements:achievement_completed(player,achievement.id) then
            if achievement.type=="meta" then
                optional_description=Localize("loc_inventory_cosmetic_item_acquisition_penance_description_multiple_requirement",true,{penance_amount=table.size(achievement.achievements)})
            else optional_description=helper.localized_description(achievement) end
        end
        local color=Color.terminal_text_body(255,true)
        local colored=Localize("loc_color_value_fomat_key",true,{value=label,r=color[2],g=color[3],b=color[4]})
        return Localize(source.display_name,true,{achievement_label=colored}),optional_description
    end)
end

local notification_class = CLASS and CLASS.ConstantElementNotificationFeed
if not notification_class then
    local ok_feed, feed = pcall(require,
        "scripts/ui/constant_elements/elements/notification_feed/constant_element_notification_feed")
    if ok_feed and type(feed) == "table" then notification_class = feed end
end
local native_false_positive_format = 'Item type %q is not defined in UiSettings.item_type_localization_lookup!'
local suppressed_types = {}
if notification_class then
    mod:hook(notification_class, "_generate_notification_data", function(func, self, message_type, data, ...)
        if message_type ~= "item_granted" and message_type ~= "penance_item_can_be_claimed" then
            return func(self, message_type, data, ...)
        end
        local item = type(data) == "table" and data or nil
        if item and item.ignore_in_notifications then return func(self, message_type, data, ...) end
        if message_type == "item_granted" and item and item.reason then item = item.item end
        local item_type = type(item) == "table" and item.item_type or nil
        if type(item_type) ~= "string" or native_types[item_type] == nil then
            return func(self, message_type, data, ...)
        end
        local active_lookup = ensure_current_item_lookup(item_type)
        -- The native 1.13.4 renderer logs this exact diagnostic unconditionally
        -- even when the lookup succeeds. Filter only the current known item,
        -- with a real, nonempty lookup in both captured/current tables.
        if not valid_key(rawget(lookup, item_type))
            or not valid_key(rawget(active_lookup, item_type)) then
            return func(self, message_type, data, ...)
        end
        local logger = Log
        local original_exception = logger and logger.exception
        if type(original_exception) ~= "function" then return func(self, message_type, data, ...) end
        logger.exception = function(system, format_string, reported_type, ...)
            if system == "ConstantElementNotificationFeed"
                and format_string == native_false_positive_format
                and reported_type == item_type then
                if not suppressed_types[item_type] then
                    suppressed_types[item_type] = true
                    mod:info("DT13Compat NEXT68.1: native unconditional notification diagnostic corrected for %s", item_type)
                end
                return nil
            end
            return original_exception(system, format_string, reported_type, ...)
        end
        local success, result = pcall(func, self, message_type, data, ...)
        logger.exception = original_exception
        if not success then error(result, 0) end
        return result
    end)
else
    mod:warning("DT13Compat notification hook unavailable at load; no unsafe UI patch installed")
end
