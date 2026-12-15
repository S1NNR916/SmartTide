-- Loadout Vault
--
-- Stores a copy of an operative's whole loadout and puts it back later. A backup holds every equipped slot
-- - weapons, curios and cosmetics - as the id the profile itself carries (a gear id for something the
-- account owns, a master item name for an always-owned definition), plus the spent talent nodes and the
-- layout version they were built against.
--
-- Reapplying hands those ids to the same calls the Operative screen uses, so the backend validates and the
-- profile is synced as a normal equip would be; anything the account no longer has is reported. The vault
-- lives in the game's own per-character save data, so it survives restarts.

local mod = get_mod("loadout_vault")

local VIEW_NAME = "loadout_vault_view"
local VIEW_PATH = "loadout_vault/scripts/mods/loadout_vault/loadout_vault_view"
local VIEW_DEFINITIONS_PATH = "loadout_vault/scripts/mods/loadout_vault/loadout_vault_view_definitions"

-- Everything a loadout is made of, grouped the way the summary reads it.
local SLOT_GROUPS = {
	{ key = "weapons", slots = { "slot_primary", "slot_secondary" } },
	{ key = "curios", slots = { "slot_attachment_1", "slot_attachment_2", "slot_attachment_3" } },
	{
		key = "cosmetics",
		slots = {
			"slot_gear_head",
			"slot_gear_upperbody",
			"slot_gear_lowerbody",
			"slot_gear_extra_cosmetic",
			"slot_portrait_frame",
			"slot_insignia",
			"slot_character_title",
			"slot_animation_emote_1",
			"slot_animation_emote_2",
			"slot_animation_emote_3",
			"slot_animation_emote_4",
			"slot_animation_emote_5",
			"slot_animation_end_of_round",
		},
	},
}

local COSMETIC_SLOTS = {}
local SLOT_ORDER = {}

do
	for i = 1, #SLOT_GROUPS do
		local group = SLOT_GROUPS[i]

		for j = 1, #group.slots do
			local slot = group.slots[j]

			SLOT_ORDER[#SLOT_ORDER + 1] = slot

			if group.key == "cosmetics" then
				COSMETIC_SLOTS[slot] = true
			end
		end
	end
end

local TALENT_LAYOUT_KEY = "talent_layout_file_path"
local TALENT_SPECIALIZATION_LAYOUT_KEY = "specialization_talent_layout_file_path"
local TALENT_PARSER_PATH = "scripts/ui/views/talent_builder_view/utilities/talent_layout_parser"
local MASTER_ITEMS_PATH = "scripts/backend/master_items"
local ITEMS_PATH = "scripts/utilities/items"
-- The game's own table of interface sounds, and the click it uses for a button press. The path is the
-- fallback because the table is a game module that may not be loaded yet when a view is built.
local UI_SOUND_EVENTS_PATH = "scripts/settings/ui/ui_sound_events"
local UI_CLICK_FALLBACK = "wwise/events/ui/play_ui_click"
-- The game's own widget builder, which every widget on every screen is made through.
local UI_WIDGET_PATH = "scripts/managers/ui/ui_widget"

-- The gear the panel lists, with the role each slot plays. Cosmetics are deliberately not shown here:
-- they are a long list of names that tells the reader very little at a glance.
local GEAR_ROWS = {
	{ slot = "slot_primary", role = "slot_role_melee", kind = "weapon" },
	{ slot = "slot_secondary", role = "slot_role_ranged", kind = "weapon" },
	{ slot = "slot_attachment_1", role = "slot_role_curio_1", kind = "curio" },
	{ slot = "slot_attachment_2", role = "slot_role_curio_2", kind = "curio" },
	{ slot = "slot_attachment_3", role = "slot_role_curio_3", kind = "curio" },
}

-- What the game calls the classes. The archetype carries a localization key for its own name, so this
-- is only the fallback for a build whose localization cannot be read.
local CLASS_NAMES = {
	adamant = "Arbitrator",
	broker = "Hive Scum",
	cryptic = "Skitarius",
	ogryn = "Ogryn",
	psyker = "Psyker",
	veteran = "Veteran",
	zealot = "Zealot",
}

-- How the game's own talent tree draws each kind of node: through the same container material, with the
-- frame texture it wears, the colour ramp that tints it, the mask that shapes its artwork and the size it
-- is drawn at passed in as that material's values.
local NODE_MATERIAL = "content/ui/materials/frames/talents/talent_icon_container"
local NODE_FRAME_DIR = "content/ui/textures/frames/talents/"
local NODE_RAMP_DIR = "content/ui/textures/color_ramps/"

-- A small node (the "stat" and "iconic" kinds) carries no artwork at all: its `icon` field IS the small
-- frame texture, and the game draws it as the small plate wearing that frame, the way its own class
-- selection screen does - so it is not pushed through the big container.
local NODE_SMALL_MATERIAL = "content/ui/materials/frames/talents/circular_small_bg"
local NODE_SMALL_FRAME_TEXTURE = "content/ui/textures/frames/talents/circular_small_frame"

-- The name the game gives each kind of node, read out in the tip. Only the starting node has none, and a
-- node with neither a name nor a talent is not worth a box.
local NODE_SHAPES = {
	ability = { frame = "hex_frame", mask = "hex_frame_mask", ramp = "talent_ability", size = 132,
		label = "loc_glossary_term_class_ability" },
	ability_modifier = { frame = "hex_frame", mask = "hex_frame_mask", ramp = "talent_ability", size = 80,
		label = "loc_glossary_talent_ability_modifier" },
	aura = { frame = "circular_frame", mask = "circular_frame_mask", ramp = "talent_aura", size = 110,
		label = "loc_glossary_term_aura" },
	aura_modifier = { frame = "circular_frame", mask = "circular_frame_mask", ramp = "talent_aura", size = 80,
		label = "loc_glossary_talent_aura_modifier" },
	broker_stimm = { frame = "diamond_frame", mask = "diamond_frame_mask", ramp = "talent_default", size = 110,
		label = "loc_stimm_lab_recipe" },
	-- The game's own table gives this kind the default ramp like every other: leaving it off lets the
	-- container's own gradient through, which tints a plain talent node with the ability red.
	default = { frame = "circular_frame", mask = "circular_frame_mask", ramp = "talent_default", size = 80,
		label = "loc_glossary_talent_default" },
	iconic = { size = 82, label = "loc_class_selection_class_iconic" },
	keystone = { frame = "circular_frame", mask = "circular_frame_mask", ramp = "talent_keystone", size = 110,
		label = "loc_glossary_talent_keystone" },
	keystone_modifier = { frame = "circular_frame", mask = "circular_frame_mask", ramp = "talent_keystone", size = 80,
		label = "loc_glossary_talent_keystone_modifier" },
	start = { size = 120 },
	stat = { size = 82, label = "loc_glossary_talent_stat" },
	tactical = { frame = "square_frame", mask = "square_frame_mask", ramp = "talent_blitz", size = 110,
		label = "loc_glossary_term_tactical" },
	tactical_modifier = { frame = "square_frame", mask = "square_frame_mask", ramp = "talent_blitz", size = 75,
		label = "loc_glossary_term_tactical" },
}

-- A mask is what clips a node's artwork to its shape: without one the container draws the artwork
-- whole, which turns a round node into a square.
local NODE_MASK_FALLBACK = NODE_FRAME_DIR .. "circular_frame_mask"
local NODE_FRAME_FALLBACK = NODE_FRAME_DIR .. "circular_frame"
local NODE_ICON_FALLBACK = "content/ui/textures/icons/talents/zealot/zealot_default_general_talent"

-- ##### Small helpers ################################################################################

-- The logger runs its first argument through string.format itself, so the format and its arguments go
-- straight through: a pre-formatted line carrying a literal '%' (the game's own item text has them) raises
-- and is dropped instead of written.
local function log(fmt, ...)
	if mod:get("debug_logging") then
		mod:info(fmt, ...)
	end
end

local function log_warning(fmt, ...)
	if mod:get("debug_logging") then
		mod:warning(fmt, ...)
	end
end

-- The window has no logger of its own - the debug gate is the mod's - so it reports what it sees while a
-- backup is being moved through this.
function mod.log_line(fmt, ...)
	log(fmt, ...)
end

local function notify(key, ...)
	if mod:get("show_notifications") == false then
		return
	end

	local text = mod:localize(key, ...)

	pcall(function()
		Managers.event:trigger("event_add_notification_message", "default", text)
	end)
end

local function notify_error(key, ...)
	local text = mod:localize(key, ...)

	pcall(function()
		Managers.event:trigger("event_add_notification_message", "alert", { text = text })
	end)
end

local function local_player()
    local manager=Managers and Managers.player
    local connection=Managers and Managers.connection
    if not manager or manager.__deleted or type(manager._num_players)~="number" or manager._num_players<=0
        or not connection or connection.__deleted or type(connection.is_initialized)~="function"
        or type(manager.local_player_safe)~="function" then return nil end
    local ready,initialized=pcall(connection.is_initialized,connection)
    if not ready or initialized~=true then return nil end
    local ok,player=pcall(manager.local_player_safe,manager,1)
    return ok and player and not player.__deleted and not player.remote and player or nil
end

local function player_profile(player)
	if not player then
		return nil
	end

	local ok, profile = pcall(player.profile, player)

	if ok and type(profile) == "table" then
		return profile
	end

	return nil
end

-- Never a bare require: a game file that aborts half way through leaves a method-less class behind,
-- and collecting that is the caller's problem. The require store hands back what is already loaded.
local function game_module(path)
	if not path then
		return nil
	end

	local ok, store = pcall(mod.get_require_store, mod, path)

	if ok and type(store) == "table" and store[1] then
		return store[1]
	end

	local ok_require, value = pcall(require, path)

	if ok_require and type(value) == "table" then
		return value
	end

	return nil
end

local function master_item_definitions()
	local master_items = game_module(MASTER_ITEMS_PATH)

	if not master_items or type(master_items.get_cached) ~= "function" then
		return {}
	end

	local ok, cached = pcall(master_items.get_cached)

	if ok and type(cached) == "table" then
		return cached
	end

	return {}
end

local function save_data()
	local save = Managers.save

	if not save or type(save.character_data) ~= "function" then
		return nil
	end

	local ok, data = pcall(save.character_data, save)

	if ok and type(data) == "table" then
		return data
	end

	return nil
end

local function queue_save()
	local save = Managers.save

	if save and type(save.queue_save) == "function" then
		pcall(save.queue_save, save)
	end
end

-- A slot's value is usually the id itself; a profile that has not been flattened yet can still hold
-- the item table.
local function slot_id(value)
	if type(value) == "string" and value ~= "" then
		return value
	end

	if type(value) == "table" then
		if type(value.gear_id) == "string" then
			return value.gear_id
		end

		if type(value.name) == "string" then
			return value.name
		end
	end

	return nil
end

local function trimmed(value)
	if type(value) ~= "string" then
		return ""
	end

	return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Wall clock seconds. The gameplay timer does not exist outside a mission and the hub runs on the
-- main timer, which is never unregistered.
local function now_seconds()
	local time_manager = Managers.time

	if time_manager and type(time_manager.time) == "function" then
		local ok, value = pcall(time_manager.time, time_manager, "main")

		if ok and type(value) == "number" then
			return value
		end
	end

	return os.clock and os.clock() or 0
end

-- ##### The vault ####################################################################################

function mod.vault()
	local data = save_data()

	if not data then
		return nil
	end

	local vault = data.loadout_vault

	if type(vault) ~= "table" then
		vault = { version = 1, entries = {}, next_index = 1 }
		data.loadout_vault = vault
	end

	if type(vault.entries) ~= "table" then
		vault.entries = {}
	end

	vault.version = tonumber(vault.version) or 1
	vault.next_index = tonumber(vault.next_index) or (#vault.entries + 1)
	vault.next_index = math.max(1, math.floor(vault.next_index))

	return vault
end

function mod.backups()
	local vault = mod.vault()

	if not vault then
		return {}
	end

	return vault.entries
end

function mod.find_backup(id)
	if id == nil then
		return nil
	end

	local entries = mod.backups()

	for i = 1, #entries do
		if entries[i].id == id then
			return entries[i], i
		end
	end

	return nil
end

function mod.trim_backups(vault)
	vault = vault or mod.vault()

	if not vault then
		return
	end

	local limit = tonumber(mod:get("max_backups")) or 50

	if limit < 1 then
		limit = 1
	end

	local entries = vault.entries

	for i = #entries, limit + 1, -1 do
		table.remove(entries, i)
	end
end

function mod.entry_item_count(entry)
	local count = 0

	for _ in pairs(entry.slots or {}) do
		count = count + 1
	end

	return count
end

-- Native 1.14 selections carry a tier and an optional choice. Older vault
-- backups retain their numeric tier for display/export; a missing choice
-- is not evidence that a choice-dependent node selected the default slot.
local function selection_parts37(value)
	local tier, choice
	if type(value)=="table" then
		for k in pairs(value) do if k~="tier" and k~="choice" then return nil end end
		tier,choice=value.tier,value.choice
	elseif type(value)=="number" then tier=value else return nil end
	if type(tier)~="number" or tier~=tier or tier<1 or tier>1000 or tier%1~=0 then return nil end
	if choice~=nil and (type(choice)~="number" or choice~=choice or choice<0 or choice>1000 or choice%1~=0) then return nil end
	return tier,choice
end
local function selection_tier37(value)
	return selection_parts37(value) or 0
end

function mod.entry_talent_count(entry)
	local count = 0

	for _, tier in pairs(entry.talents or {}) do
		count = count + selection_tier37(tier)
	end

	return count
end

-- How much gear a backup holds: the weapons and the curios, which is the number the window's heading
-- carries (cosmetics are stored, but the panel deliberately does not list them).
function mod.entry_gear_count(entry)
	local count = 0

	for i = 1, #SLOT_GROUPS do
		local group = SLOT_GROUPS[i]

		if group.key ~= "cosmetics" then
			for j = 1, #group.slots do
				if (entry.slots or {})[group.slots[j]] then
					count = count + 1
				end
			end
		end
	end

	return count
end

function mod.auto_name(profile)
	local who = (profile and profile.name) or "Operative"
	local stamp = os.date and os.date("%Y-%m-%d %H:%M") or ""

	return string.format("%s - %s", who, stamp)
end

-- ##### Storing ######################################################################################

-- What the player is actually wearing, which is not always what the profile holds: the Operative screen
-- keeps a loadout on screen until it is left, so the profile still reports the previous gear and build. The
-- active loadout slot is written as each item is equipped and each talent point is spent, which makes it the
-- fresher of the two.
function mod.live_loadout(profile)
	local profile_utils = game_module("scripts/utilities/profile_utils")
	local merged = {}

	for slot, value in pairs(type(profile.loadout) == "table" and profile.loadout or {}) do
		merged[slot] = value
	end

	local preset

	if profile_utils and type(profile_utils.get_active_profile_preset_id) == "function"
		and type(profile_utils.get_profile_preset) == "function" then
		local preset_id

		pcall(function()
			preset_id = profile_utils.get_active_profile_preset_id()
		end)

		if preset_id then
			local ok, value = pcall(profile_utils.get_profile_preset, preset_id)

			if ok and type(value) == "table" then
				preset = value

				-- A slot the loadout slot names is what the player has on screen; one it never recorded is left alone.
				for slot, id in pairs(type(value.loadout) == "table" and value.loadout or {}) do
					merged[slot] = slot_id(id)
				end
			end
		end
	end

	return merged, preset
end

function mod.capture(name)
	local player = local_player()
	local profile = player_profile(player)

	if not profile then
		notify_error("notify_no_character")

		return nil
	end

	local vault = mod.vault()

	if not vault then
		notify_error("notify_no_save")

		return nil
	end

	local include_cosmetics = mod:get("include_cosmetics") ~= false
	local loadout, preset = mod.live_loadout(profile)
	local slots = {}

	for i = 1, #SLOT_ORDER do
		local slot = SLOT_ORDER[i]

		if include_cosmetics or not COSMETIC_SLOTS[slot] then
			local id = slot_id(loadout[slot])

			if id then
				slots[slot] = id
			end
		end
	end

	local entry = {
		id = vault.next_index,
		name = name or mod.auto_name(profile),
		created_at = os.time and os.time() or 0,
		archetype = profile.archetype and profile.archetype.name or nil,
		character_name = profile.name or nil,
		slots = slots,
	}

	if mod:get("include_talents") ~= false then
		local parser = game_module(TALENT_PARSER_PATH)
		-- The loadout slot's talents are written every time a node is spent, so they are what the tree on
		-- screen holds; the profile's own selection is only brought up to date when that screen is left.
		local preset_talents = preset and type(preset.talents) == "table" and next(preset.talents) and preset.talents
		local selected = profile.selected_nodes

		if preset_talents then
			-- The slot's table is live - the screen clears and refills it as the slot is edited - so the backup
			-- keeps its own copy rather than a window onto the slot.
			local snapshot = {}

			for name, points in pairs(preset_talents) do
				snapshot[name] = type(points)=="table" and table.clone_instance(points) or points
			end

			entry.talents = snapshot
			entry.talents_version = preset.talents_version or (parser and parser.talents_version and parser.talents_version(profile))
		elseif parser and type(selected) == "table" then
			local talents = {}

			pcall(parser.filter_layout_talents, profile, TALENT_LAYOUT_KEY, selected, talents)
			pcall(parser.filter_layout_talents, profile, TALENT_SPECIALIZATION_LAYOUT_KEY, selected, talents)

			if next(talents) then
				entry.talents = talents
				entry.talents_version = parser.talents_version(profile)
			end
		end
	end

	vault.next_index = vault.next_index + 1

	table.insert(vault.entries, 1, entry)
	mod.trim_backups(vault)
	queue_save()

	log("stored backup %d (%d items, %d talent points)", entry.id, mod.entry_item_count(entry), mod.entry_talent_count(entry))
	notify("notify_saved", entry.name)

	return entry
end

function mod.delete_backup(id)
	local vault = mod.vault()

	if not vault then
		return false
	end

	local entry, index = mod.find_backup(id)

	if not entry or not index then
		return false
	end

	table.remove(vault.entries, index)
	queue_save()

	log("deleted backup %d", id)
	notify("notify_deleted", entry.name)

	return true
end

-- Every backup this operative has, removed at once - for a vault that has filled up with the same build
-- saved repeatedly, which is a lot of presses to clear one at a time.
function mod.delete_all_backups()
	local vault = mod.vault()

	if not vault then
		return false
	end

	local count = #vault.entries

	if count == 0 then
		return false
	end

	vault.entries = {}
	queue_save()

	log("deleted every backup (%d)", count)
	notify("notify_deleted_all", count)

	return true
end

function mod.rename_backup(id, name)
	local entry = mod.find_backup(id)

	name = trimmed(name)

	if not entry or name == "" then
		return false
	end

	entry.name = name
	queue_save()

	log("renamed backup %d", id)
	notify("notify_renamed", name)

	return true
end

-- Moves a backup to a row of the vault: 1 is the newest, which is the top of the window's list. The order
-- the window draws IS this list, so this is what rearranging is, and the order is what survives a restart.
-- `position` is the row it is dropped on, and it TAKES that row's place: the rows it passed shift into the
-- gap it leaves. So a drop on the row below it swaps the two, and a drop on the last row puts it at the
-- end of the list - every row, the bottom one included, is a place a backup can be put.
function mod.move_backup(id, position)
	local vault = mod.vault()

	if not vault then
		return false
	end

	local entry, index = mod.find_backup(id)

	if not entry or not index then
		return false
	end

	local entries = vault.entries
	local count = #entries
	local target = math.floor(tonumber(position) or 0)

	if target < 1 then
		target = 1
	elseif target > count then
		target = count
	end

	-- Dropped on the row it is already on.
	if target == index then
		log("backup %d is already on row %d of %d", id, index, count)

		return false
	end

	table.remove(entries, index)
	table.insert(entries, target, entry)
	queue_save()

	log("backup %d moved from row %d to row %d of %d", id, index, target, count)

	return true
end

-- ##### Reapplying ####################################################################################

function mod.can_change_loadout()
	local mechanism = Managers.mechanism

	if not mechanism or type(mechanism.profile_changes_are_allowed) ~= "function" then
		return true
	end

	local ok, allowed = pcall(mechanism.profile_changes_are_allowed, mechanism)

	if ok and allowed ~= nil then
		return allowed and true or false
	end

	return true
end

local function sync_profile(player)
	if not player then
		return
	end

	pcall(function()
		local peer_id = player:peer_id()
		local local_player_id = player:local_player_id() or 1
		local connection = Managers.connection

		if connection:is_host() then
			Managers.profile_synchronization:synchronizer_host():profile_changed(peer_id, local_player_id)
		elseif connection:is_client() then
			connection:send_rpc_server("rpc_notify_profile_changed", local_player_id)
		end
	end)
end

-- The Operative screen stores what a loadout slot holds per profile preset and puts that preset back on the
-- character whenever one is chosen or the screen is left, so the active preset is brought in line too.
local function save_to_active_preset(entry, gear_by_slot, master_by_slot)
	local profile_utils = game_module("scripts/utilities/profile_utils")

	if not profile_utils or type(profile_utils.save_item_id_for_profile_preset) ~= "function" then
		return
	end

	local preset_id

	pcall(function()
		preset_id = profile_utils.get_active_profile_preset_id()
	end)

	if not preset_id then
		return
	end

	local function record(slots)
		for slot, id in pairs(slots or {}) do
			pcall(profile_utils.save_item_id_for_profile_preset, preset_id, slot, id)
		end
	end

	record(gear_by_slot)
	record(master_by_slot)

	log("the active loadout slot was brought in line with the backup")
end

-- Splits the stored ids into the two shapes the backend call takes, and collects the slots whose item
-- the account no longer has. When the inventory cannot be read at all the ids are passed straight
-- through instead, so a failed lookup never looks like a lost item.
local function classify_slots(entry, inventory)
	local cached = master_item_definitions()
	local inventory_known = type(inventory) == "table" and next(inventory) ~= nil
	local gear_by_slot, master_by_slot, missing = {}, {}, {}

	for slot, id in pairs(entry.slots or {}) do
		local definition = cached[id]

		if inventory_known then
			if inventory[id] then
				gear_by_slot[slot] = id
			elseif definition and definition.always_owned then
				master_by_slot[slot] = id
			else
				missing[#missing + 1] = slot
			end
		elseif definition and definition.always_owned then
			master_by_slot[slot] = id
		else
			gear_by_slot[slot] = id
		end
	end

	return gear_by_slot, master_by_slot, missing
end

-- Returns "ok", "invalid", "unavailable" or "none". "invalid" means the stored points no longer fit
-- the tree, so the tree is deliberately left alone.
local function prepare_talents37(profile,entry)
	local parser=game_module(TALENT_PARSER_PATH)
	local stored=entry.talents
	if type(stored)~="table" or not next(stored) then return nil,"none" end
	local archetype=profile.archetype
	if not parser or not archetype or entry.archetype~=archetype.name
		or entry.talents_version==nil or not parser.is_same_version(entry.talents_version,parser.talents_version(profile)) then
		return nil,"invalid"
	end
	local all,infos={},{}
	local keys={TALENT_LAYOUT_KEY,TALENT_SPECIALIZATION_LAYOUT_KEY}
	for _,key in ipairs(keys) do
		local path=archetype[key]
		if path then
			local layout=game_module(path)
			if not layout or type(layout.nodes)~="table" or #layout.nodes>1024 then return nil,"invalid" end
			local tiers,nodes,groups,exclusive,slots,talents={},{},{},{},{},{}
			local total=0
			for _,node in ipairs(layout.nodes) do
				local name=node.widget_name
				if type(name)~="string" or nodes[name] then return nil,"invalid" end
				nodes[name]=node
				if stored[name]~=nil then
					if all[name] then return nil,"invalid" end
					local tier,choice=selection_parts37(stored[name])
					local cost,max=node.cost,node.max_points
					if not tier or type(cost)~="number" or cost<0 or type(max)~="number" or max<0
						or (cost==0 and tier~=1 or cost>0 and tier*cost>max) then return nil,"invalid" end
					if type(node.choices)=="table" and #node.choices>0 then
						local chosen=choice and choice>0 and node.choices[choice]
						if type(chosen)~="table" then return nil,"invalid" end
						local slot=chosen.target_slot
						if node.type=="ability_choice" then
							if type(slot)~="string" or slots[slot] then return nil,"invalid" end
							slots[slot]=name
						end
					elseif node.type=="ability_choice" or choice and choice~=0 then return nil,"invalid" end
					local row={tier=tier,choice=choice or 0}
					tiers[name]=row;all[name]=table.clone_instance(row)
					local spent=tier*cost;total=total+spent
					if node.group_name then groups[node.group_name]=(groups[node.group_name] or 0)+spent end
					if node.talent then talents[node.talent]=true end
					local req=node.requirements or {}
					local group=req.exclusive_group
					if group and group~="" then
						if exclusive[group] then return nil,"invalid" end
						exclusive[group]=name
					end
				end
			end
			-- A partial backup must not empty a second tree or silently drop a node.
			if not next(tiers) or not parser.is_talent_selection_valid(profile,key,tiers) then return nil,"invalid" end
			local limit
			if key==TALENT_LAYOUT_KEY then limit=profile.talent_points
			else limit=parser.profile_max_specialization_node_points(profile) end
			if type(limit)~="number" or total>limit then return nil,"invalid" end
			for name,row in pairs(tiers) do
				local node=nodes[name];local req=node.requirements or {}
				if req.incompatible_talent and talents[req.incompatible_talent] then return nil,"invalid" end
				local threshold=req.min_points_spent or 0
				local group=req.min_points_spent_in_group
				if threshold>(group and group~="" and (groups[group] or 0) or total-row.tier*node.cost) then return nil,"invalid" end
				if #node.parents>0 then
					local reached=0
					for _,parent in ipairs(node.parents) do
						local pn=nodes[parent];local pr=tiers[parent]
						if not pn then return nil,"invalid" end
						local need=(pn.requirements or {}).children_unlock_points or 0
						if pn.type=="start" or pr and pr.tier*pn.cost>=need then reached=reached+1 end
					end
					if reached==0 or req.all_parents_chosen and reached~=#node.parents then return nil,"invalid" end
				end
			end
			infos[key]={layout=layout,node_tiers=tiers}
		end
	end
	for name in pairs(stored) do if not all[name] then return nil,"invalid" end end
	if not next(infos) then return nil,"invalid" end
	return {infos=infos,talents=all,talents_version=parser.talents_version(profile)}
end

local function apply_talents(profile,entry,player,character_id,still_current,on_done)
	local ok,prepared,status=pcall(prepare_talents37,profile,entry)
	if not ok or not prepared then on_done(ok and status or "invalid");return end
	local service=Managers.data_service and Managers.data_service.talents
	if not service or type(service.set_talents_v2)~="function" or not still_current() then on_done("unavailable");return end
	local sent,promise=pcall(service.set_talents_v2,service,player,character_id,
		prepared.infos[TALENT_LAYOUT_KEY],prepared.infos[TALENT_SPECIALIZATION_LAYOUT_KEY])
	if not sent or not promise then on_done("unavailable");return end
	local settled=false
	local function finish(status,accepted)
		if settled then return end
		settled=true;on_done(status,accepted)
	end
	local chained=pcall(function()
		promise:next(function()
			if not still_current() or not Managers.data_service or Managers.data_service.talents~=service then finish("context_changed");return end
			finish("ok",prepared)
		end):catch(function() finish("rejected") end)
	end)
	if not chained then finish("unavailable") end
end

-- The Operative screen keeps its own working copy of the talents of the loadout slot it has open, and
-- writes that copy to the character when the screen is closed - so a reapply that wrote only the account
-- and the slot would be undone the first time the screen is left. The copy is rebuilt the way the screen
-- builds it when a slot is chosen: one filtered map per tree, validated in place.
local function sync_screen_talents(profile, entry, player)
	local ui = Managers.ui
	local stored = entry.talents

	if not ui or type(ui.view_instance) ~= "function" or type(stored) ~= "table" then
		return false
	end

	local ok, screen = pcall(ui.view_instance, ui, "inventory_background_view")

	if not ok or type(screen) ~= "table" or screen._is_own_player ~= true or screen._preview_player~=player then
		return false
	end

	local parser = game_module(TALENT_PARSER_PATH)
	local archetype = profile.archetype

	if not parser or type(parser.filter_layout_talents) ~= "function" or type(archetype) ~= "table" then
		return false
	end

	local steps = {
		{
			key = TALENT_LAYOUT_KEY,
			current = "_current_profile_equipped_talents",
			valid = "_valid_profile_equipped_talents",
		},
		{
			key = TALENT_SPECIALIZATION_LAYOUT_KEY,
			current = "_current_profile_equipped_specialization_talents",
		},
	}

	local copied = 0

	for i = 1, #steps do
		local step = steps[i]
		local path = archetype[step.key]

		if path then
			local current = parser.filter_layout_talents(profile, step.key, stored)
			screen[step.current] = current
			copied = copied + 1

			if step.valid then
				screen[step.valid] = parser.filter_layout_talents(profile, step.key, stored)
			end
		end
	end

	if copied == 0 then
		return false
	end

	log("the screen's own copy of the loadout slot's talents was brought in line (%d tree(s))", copied)

	return true
end

function mod.apply_backup(entry, callback)
	callback = callback or function() end

	local player = local_player()
	local profile = player_profile(player)

	if not player or not profile then
		notify_error("notify_no_character_reapply")
		callback(false, "no_character")

		return
	end

	if not mod.can_change_loadout() then
		notify_error("notify_not_allowed")
		callback(false, "not_allowed")

		return
	end

	local gear_service = Managers.data_service and Managers.data_service.gear
	local character_id = profile.character_id

	if not character_id and type(player.character_id) == "function" then
		local ok, id = pcall(player.character_id, player)

		if ok then
			character_id = id
		end
	end

	if not character_id or not gear_service or type(gear_service.fetch_inventory) ~= "function" then
		notify_error("notify_failed")
		callback(false, "no_service")

		return
	end

	local settled = false
	local profile_utils=game_module("scripts/utilities/profile_utils")
	local preset_ok,preset_id=false,nil
	if profile_utils and type(profile_utils.get_active_profile_preset_id)=="function" then
		preset_ok,preset_id=pcall(profile_utils.get_active_profile_preset_id)
	end
	local function still_current37()
		if not preset_ok or preset_id==nil or local_player()~=player or player:character_id()~=character_id
			or player_profile(player)~=profile or not mod.can_change_loadout() then return false end
		local ok,id=pcall(profile_utils.get_active_profile_preset_id)
		return ok and id==preset_id
	end

	local function finish(ok, reason, missing)
		if settled then
			return
		end

		settled = true

		if not ok then
			notify_error("notify_failed")
			callback(false, reason)

			return
		end

		local function finish_talents(talents_status,accepted)
			if not still_current37() then callback(false,"context_changed",missing);return end
			if talents_status=="ok" and accepted then
				-- Only a resolved native request may update the preset and screen.
				local saved=pcall(profile_utils.save_talent_nodes_for_profile_preset,preset_id,accepted.talents,accepted.talents_version)
				local synced=saved and pcall(sync_screen_talents,profile,accepted,player)
				if not saved or not synced then talents_status="local_sync_unconfirmed" end
			end
			local complete=talents_status=="ok" or talents_status=="skipped" or talents_status=="none"
			if complete then
				if mod.apply_backup_name(entry) then log("the active loadout slot now carries the backup's name") end
				notify("notify_applied",entry.name)
			else notify("notify_talents_skipped") end
			log("reapplied backup %d (talents=%s, missing=%d)", entry.id, talents_status, missing and #missing or 0)
			if missing and #missing>0 then notify("notify_missing",#missing) end
			callback(talents_status=="ok" or talents_status=="none" or talents_status=="skipped",
				talents_status~="ok" and talents_status~="none" and talents_status~="skipped" and talents_status or nil,missing)
		end
		if not still_current37() then callback(false,"context_changed",missing);return end
		if mod:get("restore_talents")~=false then
			apply_talents(profile,entry,player,character_id,still_current37,finish_talents)
		else finish_talents("skipped") end
	end

	local function equip(gear_by_slot, master_by_slot, missing)
		if not still_current37() then finish(false,"context_changed");return end
		if not next(gear_by_slot) and not next(master_by_slot) then
			finish(true, nil, missing)

			return
		end

		local profiles = Managers.data_service and Managers.data_service.profiles

		if not profiles or type(profiles.equip_items_in_slots) ~= "function" then
			finish(false, "no_service")

			return
		end

		-- The game shows its own "loadout updating" state for the same call, and clears it when it returns.
		pcall(function()
			Managers.ui:update_client_loadout_waiting_state(true)
		end)

		local ok, promise = pcall(profiles.equip_items_in_slots, profiles, character_id, gear_by_slot, master_by_slot)

		if not ok or not promise then
			finish(false, "equip_failed")

			return
		end

		local chained = pcall(function()
			promise:next(function()
				if not still_current37() then finish(false,"context_changed");return end
				-- The active loadout slot has to agree with what was applied, or the next preset change
				-- puts the old loadout back.
				save_to_active_preset(entry, gear_by_slot, master_by_slot)
				sync_profile(player)
				finish(true, nil, missing)
			end):catch(function(err)
				log("the equip request was rejected: %s", tostring(err))
				finish(false, "equip_rejected")
			end)
		end)

		if not chained then
			finish(false, "equip_failed")
		end
	end

	local read_ok, inventory_promise = pcall(gear_service.fetch_inventory, gear_service, character_id)

	if not read_ok or not inventory_promise then
		local gear_by_slot, master_by_slot, missing = classify_slots(entry, nil)
		equip(gear_by_slot, master_by_slot, missing)

		return
	end

	local chained = pcall(function()
		inventory_promise:next(function(inventory)
			local gear_by_slot, master_by_slot, missing = classify_slots(entry, inventory)
			equip(gear_by_slot, master_by_slot, missing)
		end):catch(function(err)
			log("the inventory could not be read (%s); the stored ids are being trusted instead", tostring(err))

			local gear_by_slot, master_by_slot, missing = classify_slots(entry, nil)
			equip(gear_by_slot, master_by_slot, missing)
		end)
	end)

	if not chained then
		local gear_by_slot, master_by_slot, missing = classify_slots(entry, nil)
		equip(gear_by_slot, master_by_slot, missing)
	end
end

-- ##### Item names, for the window's summary #########################################################

-- Reads the newest inventory lookup in the background. Only the window's item names depend on it, so
-- every failure path simply answers "nothing to look at".
local function fetch_inventory(on_done)
	local function done()
		if on_done then
			pcall(on_done)
		end
	end

	local profile = player_profile(local_player())
	local gear_service = Managers.data_service and Managers.data_service.gear

	if not profile or not gear_service or type(gear_service.fetch_inventory) ~= "function" then
		done()

		return
	end

	local character_id = profile.character_id

	if not character_id then
		done()

		return
	end

	local ok, promise = pcall(gear_service.fetch_inventory, gear_service, character_id)

	if not ok or not promise then
		done()

		return
	end

	local chained = pcall(function()
		promise:next(function(inventory)
			if type(inventory) == "table" then
				mod._inventory = inventory
			end

			done()
		end):catch(function()
			done()
		end)
	end)

	if not chained then
		done()
	end
end

function mod.refresh_inventory(on_done)
	mod._inventory = nil
	fetch_inventory(on_done)
end

-- The master item a stored id points at, whichever of the two shapes the id is in: a gear id the
-- account owns, or the master name of an always owned item.
function mod.item_definition(id)
	if type(id) ~= "string" or id == "" then
		return nil
	end

	local cached = master_item_definitions()
	local definition = cached[id]

	if definition then
		return definition
	end

	local instance = type(mod._inventory) == "table" and mod._inventory[id] or nil
	local master_name = type(instance) == "table" and instance.name or nil

	return master_name and cached[master_name] or nil
end

-- A weapon is listed as "Mk III Branx Pattern Arbites Shock Maul", but a card reads the way the game's
-- own weapon cards read it: the mark belongs at the end.
local function mark_last(text)
	if type(text) ~= "string" then
		return text
	end

	local mark, rest = text:match("^(Mk%s+[IVXLC]+)%s+(.+)$")

	if mark then
		return rest .. " " .. mark
	end

	return text
end

-- A weapon's name is written with its pattern in the middle of it - "Exaction Pattern Exterminator
-- Shotgun Mk VIII" - and a card reads it the way the weapon is said out loud: who made it, then the
-- weapon, then the mark, which is "Exaction Exterminator Shotgun Mk VIII". The word "Pattern" is dropped,
-- and a name the shape does not fit keeps its own wording with that one word taken out.
local function weapon_order(text)
	if type(text) ~= "string" then
		return text
	end

	local pattern, rest, mark = text:match("^(%S+) Pattern (.-) (Mk%s+[%w%-]+)$")

	if pattern then
		return string.format("%s %s %s", pattern, rest, mark)
	end

	-- The same name with no mark on the end.
	pattern, rest = text:match("^(%S+) Pattern (.+)$")

	if pattern then
		return string.format("%s %s", pattern, rest)
	end

	return (text:gsub("%s+Pattern%s+", " "))
end

-- The name the game itself writes for an item, with a part it does not have coming back as the game's own
-- "n/a", which is not part of a name.
local function flat_item_name(item)
	local items = game_module(ITEMS_PATH)

	if not items or type(items.display_name) ~= "function" or type(item) ~= "table" then
		return nil
	end

	local ok, text = pcall(items.display_name, item)

	if not ok or type(text) ~= "string" then
		return nil
	end

	text = trimmed((text:gsub("%s*n/a%s*", " ")))

	if text == "" or text == "-" or text:find("<") then
		return nil
	end

	return text
end

-- A weapon's name as the three parts the game itself holds it in: who made it (the pattern), which mark
-- it is, and the weapon itself (the family). They are read apart rather than out of the flat name the game
-- writes by hand, because a flat name can leave the mark out altogether - and because a card reads them in
-- its own order. Answers nil for anything that is not a weapon, or a weapon with none of the three.
local function weapon_name_parts(item)
	local items = game_module(ITEMS_PATH)

	if not items or type(items.is_weapon) ~= "function" or type(item) ~= "table" then
		return nil
	end

	local ok, weapon = pcall(items.is_weapon, item.item_type)

	if not ok or not weapon then
		return nil
	end

	local function part(field)
		local value = item[field]
		local loc_id = type(value) == "table" and value.loc_id

		if type(loc_id) ~= "string" or loc_id == "" or type(Localize) ~= "function" then
			return nil
		end

		local ok_localize, text = pcall(Localize, loc_id)

		if not ok_localize or type(text) ~= "string" or text == "" or text == "n/a" or text:find("<") then
			return nil
		end

		return text
	end

	local pattern = part("weapon_pattern_display_name")
	local mark = part("weapon_mark_display_name")
	local family = part("weapon_family_display_name")

	if not pattern and not mark and not family then
		return nil
	end

	return pattern, mark, family
end

-- A weapon's name the way it is said out loud: who made it, then the weapon itself, then the mark
-- ("Exaction Exterminator Shotgun Mk VIII", "Branx Arbites Shock Maul Mk III").
local function weapon_name(pattern, mark, family)
	local parts = {}

	if pattern then
		parts[#parts + 1] = pattern
	end

	if family then
		parts[#parts + 1] = family
	end

	if mark then
		parts[#parts + 1] = mark
	end

	return #parts > 0 and table.concat(parts, " ") or nil
end

-- Answers with a display name for a stored id, whichever of the two shapes it is in: a gear id the
-- account owns, or the master name of an always owned item.
function mod.item_label(id)
	local definition = mod.item_definition(id)
	local instance = type(mod._inventory) == "table" and mod._inventory[id] or nil

	-- The game's own parts first, off the item itself and then off its definition: that is where the mark
	-- of a weapon whose flat name leaves it out comes from.
	local pattern, mark, family = weapon_name_parts(instance)

	if not pattern and not mark and not family then
		pattern, mark, family = weapon_name_parts(definition)
	end

	local composed = weapon_name(pattern, mark, family)

	if composed then
		return composed
	end

	if not definition then
		return nil
	end

	-- A name the game wrote by hand ("Exaction Pattern Exterminator Shotgun Mk VIII") is turned round the
	-- same way, so both paths read alike.
	return weapon_order(mark_last(flat_item_name(definition) or definition.name or id))
end

-- The icon the game's own interface draws for a stored item, so the panel can show gear as the pictures
-- the player recognises instead of as a list of names. Nil for an item that carries none.
--
-- A weapon carries `hud_icon` and is drawn as a wide panel about 2.7 to 1; other gear carries `icon`.
function mod.item_icon(id)
	local definition = mod.item_definition(id)

	if not definition then
		return nil
	end

	local icon = definition.hud_icon or definition.icon

	return type(icon) == "string" and icon ~= "" and icon or nil
end

-- The click every one of the game's own buttons plays on press, read off the game's own sound table so a
-- press in this window sounds like a press anywhere else in the interface.
function mod.ui_click_sound()
	local events = game_module(UI_SOUND_EVENTS_PATH)
	local sound = events and (events.default_click or events.default_button_pressed)

	return type(sound) == "string" and sound or UI_CLICK_FALLBACK
end

-- How long a curio's stat line can be and still read as a card line rather than a paragraph. A weapon's
-- blessing is never shown by its description, so it needs no limit of its own.
local CURIO_LINE_LIMIT = 64

-- The item a stored blessing or perk id names, plus the pieces the game needs to name it: the item
-- itself, the module that knows how to describe it, and the rarity and value it rolled.
local function modifier_item(entry)
	local id = entry
	local value, rarity

	if type(entry) == "table" then
		id = entry.id or entry.name or entry.master_item_name
		value = entry.value or entry.perk_value or entry.trait_value
		rarity = entry.rarity or entry.perk_rarity or entry.trait_rarity
	end

	if type(id) ~= "string" or id == "" then
		return nil
	end

	local master = game_module(MASTER_ITEMS_PATH)
	local item

	if master and type(master.get_item) == "function" then
		pcall(function()
			item = master.get_item(id)
		end)
	end

	return item, id, rarity, value
end

-- The last part of a stored id, spelt out as words: the fallback when nothing else can name it.
local function modifier_fallback(id)
	local leaf = (id:match("([^/]+)$") or id):gsub("_", " ")

	return leaf:gsub("^%l", string.upper)
end

-- An item's own name, as the game shows it.
local function name_of_item(item)
	local pattern, mark, family = weapon_name_parts(item)

	return weapon_name(pattern, mark, family) or flat_item_name(item)
end

-- A perk is a stat roll, so the line a card wants for it is the description the game writes, value and
-- all. A blessing is a name: its description is a paragraph.
local function perk_line(entry)
	local item, id, rarity, value = modifier_item(entry)

	if not item then
		return id and modifier_fallback(id) or nil
	end

	local items = game_module(ITEMS_PATH)
	local text

	if items and type(items.trait_description) == "function" then
		pcall(function()
			text = items.trait_description(item, rarity, value)
		end)
	end

	if type(text) == "string" and text ~= "" and not text:find("<") then
		return text
	end

	return name_of_item(item) or modifier_fallback(id)
end

-- What a trait line came out as, once per trait per session: the raw pieces behind it, so a line that
-- is missing or reads wrongly can be answered from the log instead of by eye. A handful of lines only.
local function report_trait_line(item, id, rarity, value, description, line)
	local seen = mod._trait_reports

	if not id or (seen and seen[id]) or (mod._trait_report_count or 0) >= 6 then
		return
	end

	seen = seen or {}
	seen[id] = true
	mod._trait_reports = seen
	mod._trait_report_count = (mod._trait_report_count or 0) + 1

	log("trait line: id=%s trait=%s value=%s rarity=%s description=%s line=%s", tostring(id),
		tostring(item and (item.trait or item.name)), tostring(value), tostring(rarity), tostring(description),
		tostring(line))
end

-- The colour tags the game's own strings carry (`{#color(218,186,126)}+17%{#reset()} Maximum
-- {#color(0,255,204)}Toughness{#reset()}`) are markup, not text: a line is measured by what is READ, and
-- drawn with the tags in it so it comes out the colour the game's own inspect screen shows.
local function strip_markup(text)
	return (text:gsub("{#.-}", ""))
end

-- The game's own wording for the stat a curio's trait grants, and the colour that stat wears everywhere
-- else in the interface (Toughness is the teal one, Stamina the warm one), so a line built here reads
-- the same as the one the game writes for the trait.
local STAT_VALUE_COLOUR = "218,186,126"

local STAT_LABELS = {
	extra_max_amount_of_wounds = { word = "Wounds", prefix = "Maximum " },
	max_health_modifier = { word = "Health", prefix = "Maximum " },
	stamina_modifier = { word = "Stamina", prefix = "Maximum ", colour = "255,160,122" },
	stamina_regeneration_modifier = { word = "Stamina Regeneration" },
	toughness_bonus = { word = "Toughness", prefix = "Maximum ", colour = "0,255,204" },
}

-- The line a curio's trait stands for, built from the trait's OWN data when the game cannot write it out:
-- the trait's buff template names the stat and how it is shown, the entry carries the roll the curio
-- landed on, and the label is the game's word for that stat ("+17% Toughness", "+3 Stamina"). Nil for a
-- trait that is not one of those stats, so the line is left out rather than printed from a raw key.
local function trait_stat_line(item, value)
	local name = type(item) == "table" and (item.trait or item.name) or nil
	local templates = name and game_module("scripts/settings/buff/buff_templates") or nil
	local template = templates and templates[name] or nil

	if not template then
		return nil
	end

	local roll = tonumber(value) or 1
	local lines = {}

	for stat_key, label in pairs(STAT_LABELS) do
		local lerped = template.lerped_stat_buffs and template.lerped_stat_buffs[stat_key]
		local plain = template.stat_buffs and template.stat_buffs[stat_key]
		local amount

		if type(lerped) == "table" and tonumber(lerped.min) and tonumber(lerped.max) then
			local min, max = tonumber(lerped.min), tonumber(lerped.max)

			amount = min + (max - min) * roll
		elseif type(plain) == "number" then
			amount = plain
		elseif type(plain) == "table" and #plain > 1 then
			-- A stepped range: the roll picks one of the steps.
			local step = math.floor(1 + (#plain - 1) * roll + 0.5)

			amount = plain[math.max(1, math.min(#plain, step))]
		end

		if type(amount) == "number" then
			local shown = template.localization_info and template.localization_info[stat_key]
			local roll = shown == "percentage"
				and string.format("+%d%%", math.floor(amount * 100 + 0.5))
				or string.format("+%d", math.floor(amount + 0.5))
			local word = label.colour
				and string.format("{#color(%s)}%s{#reset()}", label.colour, label.word)
				or label.word

			lines[#lines + 1] = string.format("{#color(%s)}%s{#reset()} %s%s", STAT_VALUE_COLOUR, roll,
				label.prefix or "", word)
		end
	end

	table.sort(lines)

	return #lines > 0 and table.concat(lines, ", ") or nil
end

-- A trait line. A weapon's blessing is shown by NAME: the game's own description for one is a paragraph, or
-- a stat line that belongs under the card's perk rolls. A curio's trait IS its main stat, and the name it
-- wears says nothing about what the curio does - so a curio shows the trait's description ("+17% Toughness"),
-- or that stat built from the trait's own data, or nothing at all rather than a name.
local function blessing_line(entry, kind)
	local item, id, rarity, value = modifier_item(entry)
	local items = item and game_module(ITEMS_PATH) or nil
	local description

	if item and items and type(items.trait_description) == "function" then
		pcall(function()
			description = items.trait_description(item, rarity, value)
		end)
	end

	-- What the game writes for a curio's trait is what the game's own item screens show, colour tags and
	-- all, and it is used whenever it fits once the markup is taken off; a weapon's blessing is named
	-- above it, so its description is never the line.
	local curio = kind == "curio"
	local plain = type(description) == "string" and strip_markup(description) or ""
	local readable = curio and plain ~= "" and not plain:find("<") and #plain <= CURIO_LINE_LIMIT
	local line

	if readable then
		line = description
	elseif curio then
		line = trait_stat_line(item, value)
	elseif item then
		line = name_of_item(item) or modifier_fallback(id)
	elseif id then
		line = modifier_fallback(id)
	end

	report_trait_line(item, id, rarity, value, description, line)

	return line
end

-- An item's own name, as the game shows it.
function name_of_item(item)
	local items = game_module(ITEMS_PATH)

	if not items or type(items.display_name) ~= "function" then
		return nil
	end

	local ok, text = pcall(items.display_name, item)

	if ok and type(text) == "string" and text ~= "" and text ~= "-" and not text:find("<") then
		return text
	end

	return nil
end

-- The stored gear as it is drawn: the weapons as cards of their own, and the curios as one group. A
-- weapon card lists its perk rolls first and its blessings under them; a curio lists its blessing first
-- and its perks under it.
function mod.describe_gear(entry)
	local weapons, curios = {}, {}
	local slots = entry.slots or {}

	for i = 1, #GEAR_ROWS do
		local row = GEAR_ROWS[i]
		local id = slots[row.slot]

		if id then
			local instance = type(mod._inventory) == "table" and mod._inventory[id] or nil
			local perks, blessings = {}, {}

			if type(instance) == "table" then
				-- Only as many lines as the block they are drawn in has room for, so a heavily rolled item
				-- cannot grow past its own card.
				local perk_limit = row.kind == "weapon" and 2 or 3
				local blessing_limit = row.kind == "weapon" and 2 or 1
				local count = 0

				for j = 1, math.min(#(instance.traits or {}), blessing_limit) do
					local line = blessing_line(instance.traits[j], row.kind)

					if line then
						count = count + 1
						blessings[count] = line
					end
				end

				count = 0

				for j = 1, math.min(#(instance.perks or {}), perk_limit) do
					local line = perk_line(instance.perks[j])

					if line then
						count = count + 1
						perks[count] = line
					end
				end
			end

			if row.kind == "weapon" then
				weapons[#weapons + 1] = {
					role = row.role,
					label = mod.item_label(id) or mod:localize("vault_unknown_item"),
					icon = mod.item_icon(id),
					perks = #perks > 0 and table.concat(perks, "\n") or nil,
					blessings = #blessings > 0 and table.concat(blessings, "\n") or nil,
				}
			else
				-- A curio reads as its main stat first and its rolls under it, and the two are drawn at
				-- different sizes: the stat line is the one that says what the curio does.
				curios[#curios + 1] = {
					role = row.role,
					line = blessings[1],
					perks = #perks > 0 and table.concat(perks, "\n") or nil,
				}
			end
		end
	end

	return { weapons = weapons, curios = curios }
end

-- The name the player gave their active loadout, when the loadout naming mod is installed and they set
-- one, so a backup reads like the loadout it came from rather than like a timestamp.
function mod.loadout_name()
	local names = type(get_mod) == "function" and get_mod("LoadoutNames") or nil

	if not names or type(names.get_loadout_name) ~= "function" then
		return nil
	end

	local profile_utils = game_module("scripts/utilities/profile_utils")
	local preset_id

	if profile_utils and type(profile_utils.get_active_profile_preset_id) == "function" then
		pcall(function()
			preset_id = profile_utils.get_active_profile_preset_id()
		end)
	end

	if not preset_id then
		return nil
	end

	local ok, name = pcall(names.get_loadout_name, preset_id, nil)

	if ok and type(name) == "string" then
		local text = trimmed(name)

		if text ~= "" then
			return text
		end
	end

	return nil
end

-- The other half of that: a backup's name becomes the name of the loadout slot it is put back on, when
-- the loadout naming mod is installed and running. Its own name field is filled in as well, because that
-- field is read back into the mod when the Operative screen is left - a name written only behind its
-- back would be replaced by the one its field was showing the first time the player goes back.
function mod.apply_backup_name(entry)
	local name = entry and entry.name

	if type(name) ~= "string" then
		return false
	end

	local text = trimmed(name)

	if text == "" then
		return false
	end

	local names = type(get_mod) == "function" and get_mod("LoadoutNames") or nil

	if not names or type(names.set_loadout_name) ~= "function" then
		return false
	end

	if type(names.is_enabled) == "function" then
		local ok, enabled = pcall(names.is_enabled, names)

		if ok and enabled == false then
			return false
		end
	end

	local profile_utils = game_module("scripts/utilities/profile_utils")
	local preset_id

	if profile_utils and type(profile_utils.get_active_profile_preset_id) == "function" then
		pcall(function()
			preset_id = profile_utils.get_active_profile_preset_id()
		end)
	end

	if not preset_id then
		return false
	end

	local ok = pcall(names.set_loadout_name, preset_id, text)

	if not ok then
		return false
	end

	pcall(function()
		local view = Managers.ui:view_instance("inventory_background_view")
		local element = view and view._profile_presets_element
		local widget = element and element._widgets_by_name and element._widgets_by_name.loadout_name_tbox

		if widget and widget.content then
			widget.content.input_text = text
		end
	end)

	return true
end

-- A string the game's own localization wrote for a key, or nil when it has none. A key the game does not
-- know comes back wrapped in <>, which is how an unlocalized key is told from a phrase.
local function game_text(key)
	if type(key) ~= "string" or key == "" or type(Localize) ~= "function" then
		return nil
	end

	local ok, text = pcall(Localize, key)

	if ok and type(text) == "string" and text ~= "" and not text:find("<") then
		return text
	end

	return nil
end

-- The archetype's own class name, localized, so the summary says "Arbitrator" rather than "adamant".
function mod.archetype_label(name)
	if type(name) ~= "string" or name == "" then
		return ""
	end

	local archetypes = game_module("scripts/settings/archetype/archetypes")
	local archetype = archetypes and archetypes[name]
	local key = archetype and (archetype.archetype_name or archetype.display_name)
	local text = game_text(key)

	if text then
		return text
	end

	return CLASS_NAMES[name] or name
end

-- The right hand panel's heading: when the backup was made, which class it belongs to and how much it
-- holds. One block of text, so the lines can never land on top of each other. The gear itself is listed
-- beneath this as icon rows, and cosmetics are deliberately not listed at all: a long column of names
-- tells the reader very little at a glance.
function mod.describe_backup(entry)
	local lines = {}

	if entry.created_at and entry.created_at > 0 and os.date then
		lines[#lines + 1] = mod:localize("vault_stored_at", os.date("%Y-%m-%d %H:%M", entry.created_at))
	else
		lines[#lines + 1] = mod:localize("vault_stored_unknown")
	end

	if entry.archetype then
		lines[#lines + 1] = mod:localize("vault_class", mod.archetype_label(entry.archetype))
	end

	lines[#lines + 1] = mod:localize("vault_counts", mod.entry_gear_count(entry), mod.entry_talent_count(entry))

	return table.concat(lines, "\n")
end

-- What the tree drew, once per backup selected: how many nodes the backup lights and how many lines join
-- them. "The tree does not follow the selection" is otherwise indistinguishable from "the two backups
-- carry the same build", which no screenshot can tell apart.
local function report_tree(entry, tree)
	local key = tostring(entry.id) .. ":" .. tostring(tree.mode)

	if mod._tree_report_id == key then
		return
	end

	mod._tree_report_id = key

	local stored, lit = 0, 0
	local names = {}

	for _, tier in pairs(entry.talents or {}) do
		stored = stored + selection_tier37(tier)
	end

	for i = 1, #tree.nodes do
		if tree.nodes[i].taken then
			lit = lit + 1
			names[#names + 1] = tostring(tree.nodes[i].name)
		end
	end

	table.sort(names)

	log("tree: backup %s (%s) tree=%s drew %d nodes, %d of them lit, %d links (%d points stored): %s",
		tostring(entry.id), tostring(entry.name), tostring(tree.mode), #tree.nodes, lit, #tree.links, stored,
		table.concat(names, " "))
end

-- The trees a class has: the talents always, plus the specialization tree when its archetype names one -
-- the broker is the only class that does, and its Stimm Lab is a layout of its own with its own
-- coordinates, so the window shows one tree at a time and a button switches between them.
function mod.tree_choices(archetype)
	if type(archetype) ~= "table" then
		local profile = player_profile(local_player())

		archetype = profile and profile.archetype or nil
	end

	local choices = {
		{ key = "talents", layout_key = TALENT_LAYOUT_KEY, label = mod:localize("tree_talents") },
	}

	if type(archetype) == "table" and archetype[TALENT_SPECIALIZATION_LAYOUT_KEY] then
		choices[#choices + 1] = {
			key = "stimm",
			layout_key = TALENT_SPECIALIZATION_LAYOUT_KEY,
			label = mod:localize("tree_stimm_lab"),
		}
	end

	return choices
end

-- The label of the button that switches the tree, naming the tree a press would show instead. Nil when
-- the class has only the one tree, which is what keeps the button off the window.
function mod.tree_switch_label(mode)
	local choices = mod.tree_choices()
	local current = mode or (choices[1] and choices[1].key)
	local other

	for i = 1, #choices do
		if choices[i].key ~= current then
			other = choices[i]
		end
	end

	if not other then
		return nil
	end

	return mod:localize("tree_switch_to", other.label)
end

-- What the window reads out when a node is moused over: the kind of node it is, the talent's name and what
-- it does at the rank this backup has in it. The reading is the game's own - the name and the description
-- come from the same parser the tree's tooltip and the tactical overlay use, told the points the backup spent
-- in that node (the tier it holds, times the node's cost) - and it is done once, when the tree is built.
local function build_node_tip(archetype, node, tier, label_key)
	local talent = node.talent

	if type(talent) ~= "table" then
		local talents = archetype and archetype.talents

		talent = talents and talents[talent or ""] or nil
	end

	if type(talent) ~= "table" then
		return nil
	end

	local points = selection_tier37(tier) * (tonumber(node.cost) or 0)
	local parser = game_module(TALENT_PARSER_PATH)
	local colour, title, body

	pcall(function()
		colour = Color.ui_terminal(255, true)
	end)

	if parser and type(parser.talent_title) == "function" then
		pcall(function()
			title = parser.talent_title(talent, points, colour)
			body = parser.talent_description(talent, points, colour)
		end)
	end

	title = type(title) == "string" and trimmed(title) or nil
	body = type(body) == "string" and trimmed(body) or nil

	-- A talent the parser cannot name still has the name the game wrote for it.
	if not title then
		title = type(talent.name) == "string" and trimmed(talent.name) or nil

		if title == "" then
			title = nil
		end
	end

	if not title and not body then
		return nil
	end

	return {
		kind = game_text(label_key),
		title = title,
		body = body,
	}
end

-- The stored talent nodes drawn as the tree they came from: nodes normalised into a 0..1 box (nx across,
-- ny down) with whether each one was taken, so the window can lay them out at any size.
function mod.talent_tree(entry, mode)
	local profile = player_profile(local_player())

	if not profile then
		return nil
	end

	local archetype = profile.archetype

	if not archetype then
		return nil
	end

	local stored = entry.talents or {}

	-- A backup that carries no talent points has no tree to show: an all-dim one would read as a build
	-- with nothing spent in it.
	if not next(stored) then
		return nil
	end

	local choices = mod.tree_choices(archetype)

	-- Counted so the window's debug line can say whether a press is reaching this at all.
	mod._tree_calls = (tonumber(mod._tree_calls) or 0) + 1

	local function stored_points(layout_key)
		local layout = game_module(archetype[layout_key])
		local points = 0

		if layout and type(layout.nodes) == "table" then
			for i = 1, #layout.nodes do
				points = points + selection_tier37(stored[layout.nodes[i].widget_name])
			end
		end

		return points
	end

	local chosen

	for i = 1, #choices do
		if choices[i].key == mode then
			chosen = choices[i]
		end
	end

	-- Nothing picked yet: show the tree this backup spent its points in, so a build made in the Stimm Lab
	-- opens on the Stimm Lab rather than on an empty talent tree.
	if not chosen then
		chosen = choices[1]

		if #choices > 1 and stored_points(chosen.layout_key) == 0
			and stored_points(choices[2].layout_key) > 0 then
			chosen = choices[2]
		end
	end

	local nodes = {}
	local index_by_name = {}
	local min_x, max_x, min_y, max_y

	local function add_layout(layout_key)
		local layout = game_module(archetype[layout_key])

		if not layout or type(layout.nodes) ~= "table" then
			return
		end

		for i = 1, #layout.nodes do
			local node = layout.nodes[i]
			local x = tonumber(node.x)
			local y = tonumber(node.y)

			if x and y and type(node.widget_name) == "string" then
				local tier = selection_tier37(stored[node.widget_name])
				local shape = NODE_SHAPES[node.type] or NODE_SHAPES.default
				local raw_icon = type(node.icon) == "string" and node.icon or nil
				local icon = raw_icon or NODE_ICON_FALLBACK
				local start = node.type == "start"
				-- A small node is recognised by its kind or by the frame texture it carries as its `icon`,
				-- which is the test the game's own screens make. It is only ever consulted on a node that
				-- actually names an icon, so the fallback artwork can never be mistaken for one.
				local stat = not start
					and (node.type == "stat" or node.type == "iconic" or raw_icon == NODE_SMALL_FRAME_TEXTURE)
				local plain = start or stat

				nodes[#nodes + 1] = {
					x = x,
					y = y,
					name = node.widget_name,
					parents = node.parents,
					-- A starting node's icon IS its own material, and a small node's icon is its frame
					-- texture rather than artwork, so it is drawn through the small plate instead. Every
					-- other node goes through the shared container with these as that material's values.
					material = start and icon or (stat and NODE_SMALL_MATERIAL or NODE_MATERIAL),
					icon = plain and nil or icon,
					-- The Stimm Lab's starting node is the one starting node in the game whose centre frame has
					-- a hole in it: that view draws a globe in the hole. The frame is the node's own icon, so
					-- the icon is what names the node that wants the globe.
					center = (start and icon == "content/ui/materials/frames/talents/circle_center_stimm_frame")
						and "content/ui/materials/frames/talents/stimm_center_globe" or nil,
					frame = plain and nil or (shape.frame and (NODE_FRAME_DIR .. shape.frame) or NODE_FRAME_FALLBACK),
					gradient_map = plain and nil or (shape.ramp and (NODE_RAMP_DIR .. shape.ramp) or nil),
					icon_mask = plain and nil or (shape.mask and (NODE_FRAME_DIR .. shape.mask) or NODE_MASK_FALLBACK),
					size = shape.size,
					start = start,
					stat = stat,
					points = tier,
					taken = tier > 0,
					cost = tonumber(node.cost) or 0,
					tip = build_node_tip(archetype, node, tier, shape.label),
				}

				index_by_name[node.widget_name] = #nodes

				min_x = math.min(min_x or x, x)
				max_x = math.max(max_x or x, x)
				min_y = math.min(min_y or y, y)
				max_y = math.max(max_y or y, y)
			end
		end
	end

	add_layout(chosen.layout_key)

	if #nodes == 0 or not min_x then
		return nil
	end

	local span_x = max_x - min_x
	local span_y = max_y - min_y

	for i = 1, #nodes do
		local node = nodes[i]

		node.nx = span_x > 0 and (node.x - min_x) / span_x or 0.5
		node.ny = span_y > 0 and (node.y - min_y) / span_y or 0.5
	end

	-- The lines the tree draws from every node to each of its parents, as indices into the node list.
	local links = {}

	for i = 1, #nodes do
		local parents = nodes[i].parents

		if type(parents) == "table" then
			for j = 1, #parents do
				local from = index_by_name[parents[j]]

				if from then
					links[#links + 1] = { from = from, to = i }
				end
			end
		end
	end

	local tree = {
		nodes = nodes,
		links = links,
		span_x = span_x,
		span_y = span_y,
		taken = mod.entry_talent_count(entry),
		version = entry.talents_version,
		-- Which of the class's trees this is, so the window can label the button that switches to the other.
		mode = chosen.key,
	}

	report_tree(entry, tree)

	return tree
end

-- The window draws a tree's lines from a pool of widgets, so a tree that needs more lines than the pool
-- holds would lose its last ones silently - which reads as "some connecting lines are missing" and
-- leaves nothing in the log to say why.
function mod.log_tree_links(total, pool)
	if mod._tree_link_report == total then
		return
	end

	mod._tree_link_report = total

	log("tree: %d links but the window can draw %d, so %d are left out (TREE_LINK_MAX)", total, pool,
		total - pool)
end

-- ##### Installing the window ########################################################################

-- Everything about installing the window is reported unconditionally: when a keybind opens nothing,
-- the log has to say where it stopped rather than leaving a silent dead end.

local function view_handler()
	local ui = Managers.ui
	local handler = ui and ui._view_handler

	if handler and type(handler._view_list) == "table" then
		return handler
	end

	return nil
end

-- `UIManager.view_is_available` reads the game's own view table, so the fallback writes there too.
local function views_table()
	local module = game_module("scripts/ui/views/views")

	if type(module) == "table" then
		return module
	end

	local handler = view_handler()

	return handler and handler._view_list or nil
end

local function view_is_known()
	local handler = view_handler()

	if handler and handler._view_list[VIEW_NAME] ~= nil then
		return true
	end

	local views = views_table()

	return views ~= nil and views[VIEW_NAME] ~= nil
end

-- A fresh table each time: the direct install and the registration must not share one.
local function view_settings_table()
	return {
		name = VIEW_NAME,
		init_view_function = function()
			return true
		end,
		class = "LoadoutVaultView",
		path = VIEW_PATH,
		package = "packages/ui/views/options_view/options_view",
		display_name = "Loadout Vault",
		-- The window draws its own background: the screen this is opened from hides the game world, so there
		-- is nothing behind it to blur.
		disable_game_world = false,
		load_always = true,
		state_bound = true,
		close_on_hotkey_pressed = true,
		enter_sound_events = { "wwise/events/ui/play_ui_enter_short" },
		exit_sound_events = { "wwise/events/ui/play_ui_back_short" },
	}
end

local function import_view_files()
	if mod._view_files_imported then
		return
	end

	mod._view_files_imported = true

	pcall(mod.add_require_path, mod, VIEW_PATH)
	pcall(mod.add_require_path, mod, VIEW_DEFINITIONS_PATH)

	-- Executes the view file, which declares the view class the loader looks up by name.
	pcall(mod.io_dofile, mod, VIEW_PATH)
end

local function install_view()
	import_view_files()

	local registered = false

	if type(mod.register_view) == "function" then
		local ok, err = pcall(mod.register_view, mod, {
			view_name = VIEW_NAME,
			view_settings = view_settings_table(),
			view_transitions = {},
			view_options = {
				close_all = false,
				close_previous = false,
			},
		})

		registered = ok

		if not ok then
			log_warning("the vault window could not be registered (%s); installing it directly instead", tostring(err))
		end
	end

	if not view_is_known() then
		-- Either the framework's registration is unavailable, or the view handler did not exist when it
		-- ran. Put the settings where the game itself reads them.
		local handler = view_handler()
		local views = views_table()

		if handler then
			pcall(function()
				handler._view_list[VIEW_NAME] = handler._view_list[VIEW_NAME] or view_settings_table()
			end)
		end

		if views and views ~= (handler and handler._view_list) then
			pcall(function()
				views[VIEW_NAME] = views[VIEW_NAME] or view_settings_table()
			end)
		end
	end

	return view_is_known(), registered
end

-- Reports the outcome once per change, so a state change cannot flood the log.
local function install_view_and_report()
	local known, registered = install_view()
	local state = known and "installed" or "not installed"

	if state ~= mod._view_install_state then
		mod._view_install_state = state
		log("vault window %s (registered=%s, view handler=%s)", state, tostring(registered),
			tostring(view_handler() ~= nil))
	end

	return known
end

-- ##### Commands #####################################################################################

-- One press can reach a command twice (the framework's keybind and the mod's own poll), so each command
-- carries the same short guard the open key does.
local function pressed_once(stamp_field, seconds)
	local now = now_seconds()
	local last = mod[stamp_field]

	if last and (now - last) < seconds then
		return false
	end

	mod[stamp_field] = now

	return true
end

function mod.create_backup()
	if not pressed_once("_last_backup_at", 0.3) then
		return
	end

	local profile = player_profile(local_player())
	-- A backup is named after the loadout it was taken from when that loadout has a name of its own, and
	-- after the operative and the date otherwise. The Rename button is where a name is typed.
	local name = mod.loadout_name() or mod.auto_name(profile)

	mod.capture(name)

	if mod._view then
		mod._view:refresh()
	end
end

function mod.restore_newest()
	if not pressed_once("_last_restore_at", 0.3) then
		return
	end

	local entries = mod.backups()
	local entry = entries[1]

	if not entry then
		notify_error("notify_no_backups")

		return
	end

	mod.confirm_apply(entry)
end

-- The bulk delete: the key that empties this operative's vault, with the confirmation the window's Delete
-- button asks for.
function mod.delete_all_flow()
	if not pressed_once("_last_delete_all_at", 0.3) then
		return false
	end

	return mod.confirm_delete_all(function()
		if mod._view then
			mod._view:refresh()
		end
	end)
end

function mod.open_vault(...)
	-- The framework calls a keybind's function with the pressed state and a button's function with
	-- nothing, and this mod's own poll passes a name, so the log can always say what was pressed.
	local source = type((...)) == "string" and (...) or (select("#", ...) > 0 and "keybind" or "button")
	local ui = Managers.ui

	if not ui then
		notify_error("notify_view_failed")

		return
	end

	-- The framework's keybind and the mod's own poll can both fire for one press; only one may act.
	local now = now_seconds()

	if mod._last_open_at and (now - mod._last_open_at) < 0.3 then
		return
	end

	mod._last_open_at = now

	if ui:view_active(VIEW_NAME) then
		mod.close_vault()
		log("open_vault (%s): the window was closed", source)

		return
	end

	-- The window is only usable where the game itself lets a loadout be changed - the Mourningstar and its
	-- screens, the training grounds and the menus - so a key pressed in a mission opens nothing. A window that
	-- is somehow already up is still closed by the branch above, so nothing can get stuck open.
	if not mod.can_change_loadout() then
		log("open_vault (%s): the window was refused - this is not somewhere a loadout can be changed", source)
		notify_error("notify_not_allowed")

		return
	end

	-- The window is installed at load, but the view handler may not have existed yet, so try again here.
	if not view_is_known() then
		install_view_and_report()
	end

	if not view_is_known() then
		log_warning("open_vault (%s): the window is not in the view list, so there is nothing to open", source)
		notify_error("notify_view_unavailable")

		return
	end

	-- The window is drawn over whatever is already up and never closes the screens below it: closing one out
	-- from under the player is what left the view stack in a state the game could not get out of.
	local ok, result = pcall(ui.open_view, ui, VIEW_NAME, nil, nil, nil, nil, { vault_mod = mod })

	if not ok then
		log_warning("open_vault (%s): open_view raised: %s", source, tostring(result))
		notify_error("notify_view_failed")
	elseif result == false then
		log_warning("open_vault (%s): open_view refused to open the window", source)
		notify_error("notify_view_failed")
	else
		log("open_vault (%s): the window was opened", source)
	end
end

-- One way to close the window, for all three of its closers (escape, the button and the key).
--
-- A close can be REFUSED: `UIViewHandler.close_view` bails when the view is already closing, and a view with
-- a transition waits for a fade a mod view never runs. A close that did not take is asked again the hard way.
function mod.close_vault()
	if not Managers.ui or not Managers.ui:view_active(VIEW_NAME) then
		return false
	end

	pcall(Managers.ui.close_view, Managers.ui, VIEW_NAME)

	if not Managers.ui:view_active(VIEW_NAME) then
		return true
	end

	mod._force_close_at = now_seconds() + 0.4

	return true
end

-- The key is declared as a keybind so it stays rebindable, and polled here directly besides: a keybind the
-- framework silently drops is a dead end the player cannot diagnose. The options menu stores it in the
-- engine's own local name ("f7", or "oem_1 (: ;)" for a labelled key), which only the engine's Keyboard and
-- Mouse tables answer - so the lookup goes through them.
local function key_binding(setting_id)
	local keys = mod:get(setting_id)
	local local_name = type(keys) == "table" and keys[1] or keys

	if type(local_name) == "table" then
		local_name = local_name.key or local_name.name or local_name[1]
	end

	if type(local_name) ~= "string" or local_name == "" then
		return nil
	end

	local cache = mod._key_cache

	if not cache then
		cache = {}
		mod._key_cache = cache
	end

	local cached = cache[setting_id]

	if cached and cached.name == local_name then
		return cached
	end

	local device = string.find(local_name, "^mouse") and rawget(_G, "Mouse") or rawget(_G, "Keyboard")
	local index

	if device and type(device.button_index) == "function" then
		pcall(function()
			index = device.button_index(local_name)
		end)
	end

	if not index then
		cache[setting_id] = nil

		return nil
	end

	cache[setting_id] = { name = local_name, device = device, index = index }

	return cache[setting_id]
end

-- One bound key, polled every frame: the action runs on the frame the key goes down, and the resolved
-- binding (or why it could not be read) is reported once, so "the key does nothing" is diagnosable.
local function poll_key(setting_id, label, run)
	local binding = key_binding(setting_id)
	local down_state = mod._key_down

	if not down_state then
		down_state = {}
		mod._key_down = down_state
	end

	local reported = mod._key_reported

	if not reported then
		reported = {}
		mod._key_reported = reported
	end

	if not binding then
		if not reported[setting_id] then
			reported[setting_id] = true
			log_warning("the %s key could not be read (%s = %s)", label, setting_id, tostring(mod:get(setting_id)))
		end

		down_state[setting_id] = false

		return
	end

	if not reported[setting_id] then
		reported[setting_id] = true
		log("the %s key is polled as '%s'", label, binding.name)
	end

	local down = false

	pcall(function()
		down = binding.device.pressed(binding.index) and true or false
	end)

	if down and not down_state[setting_id] then
		run("key poll")
	end

	down_state[setting_id] = down
end

function mod.update()
	-- A close the framework refused is asked again the hard way.
	if mod._force_close_at and now_seconds() >= mod._force_close_at then
		mod._force_close_at = nil

		if Managers.ui and Managers.ui:view_active(VIEW_NAME) then
			local handler = view_handler()
			local closing = nil

			if handler then
				pcall(function()
					closing = handler:is_view_closing(VIEW_NAME)
				end)
			end

			log_warning("the window would not close by itself (closing=%s); it was closed the hard way",
				tostring(closing))
			pcall(Managers.ui.close_view, Managers.ui, VIEW_NAME, true)
		end
	end

	-- A view is drawn in the block of layers it was opened with, so whatever is opened after it lands on top.
	mod:keep_on_top()

	poll_key("open_vault", "open", mod.open_vault)
	poll_key("hotkey_backup", "back up", mod.create_backup)
	poll_key("hotkey_restore", "reapply", mod.restore_newest)
	poll_key("hotkey_delete_all", "delete all", mod.delete_all_flow)
end

-- Closes the window when another screen has been opened over it.
--
-- The view handler draws the view it opened LAST on top and gives it its own block of 50 widget layers, so a
-- screen opened after the window covers it, both sets of text showing through each other. There is no way to
-- bring a view back to the front, so the window gets out of the way - the key opens it again, on top.
local function keep_on_top_impl()
	if not Managers.ui or not Managers.ui:view_active(VIEW_NAME) then
		return
	end

	local handler = view_handler()
	local top

	if handler and type(handler.active_top_view) == "function" then
		pcall(function()
			top = handler:active_top_view()
		end)
	end

	if type(top) ~= "string" or top == VIEW_NAME then
		return
	end

	-- A screen that is on its way out is not covering anything.
	local closing = false

	if type(handler.is_view_closing) == "function" then
		pcall(function()
			closing = handler:is_view_closing(top) and true or false
		end)
	end

	if closing then
		return
	end

	log("closing the window: '%s' was opened over it", top)
	mod.close_vault()
end

function mod.keep_on_top()
	keep_on_top_impl()
end

-- Every press that cannot be taken back asks the same way - the game's own popup, a Confirm that runs `run`
-- and a Cancel that does nothing - with the placeholders the description wants in `...`. It answers whether
-- the prompt is up, and whether there was anything to ask with at all.
local function ask_to_confirm(title_key, text_key, run, ...)
	local event_manager = Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return false, false
	end

	local context = {
		title_text_unlocalized = mod:localize(title_key),
		description_text_unlocalized = mod:localize(text_key, ...),
		options = {
			{
				text = mod:localize("popup_confirm"),
				no_localization = true,
				close_on_pressed = true,
				callback = run,
			},
			{
				text = mod:localize("popup_cancel"),
				no_localization = true,
				close_on_pressed = true,
			},
		},
	}

	local ok = pcall(event_manager.trigger, event_manager, "event_show_ui_popup", context, nil)

	return ok and true or false, true
end

function mod.confirm_apply(entry, on_done)
	local function run()
		mod.apply_backup(entry, function(ok)
			if mod._view then
				mod._view:refresh()
			end

			if on_done then
				on_done(ok)
			end
		end)
	end

	-- The option can switch the question off, and a prompt that could not be raised falls through to the
	-- apply rather than leaving the press with nothing.
	if mod:get("confirm_apply") == false
		or not ask_to_confirm("popup_apply_title", "popup_apply_text", run, entry.name)
	then
		run()
	end
end

function mod.confirm_delete(entry, on_done)
	local function run()
		mod.delete_backup(entry.id)

		if on_done then
			on_done()
		end
	end

	-- With nothing to ask with the delete goes through; otherwise it waits for the prompt, because a delete
	-- is not something to do unasked.
	local _, can_ask = ask_to_confirm("popup_delete_title", "popup_delete_text", run, entry.name)

	if not can_ask then
		run()
	end
end

-- Emptying the vault cannot be taken back one backup at a time, so it asks first, naming the count.
function mod.confirm_delete_all(on_done)
	local count = #mod.backups()

	if count == 0 then
		notify_error("notify_nothing_to_delete")

		return false
	end

	local function run()
		mod.delete_all_backups()

		if on_done then
			on_done()
		end
	end

	local _, can_ask = ask_to_confirm("popup_delete_all_title", "popup_delete_all_text", run, count)

	if not can_ask then
		run()
	end

	return true
end

-- The longest name a backup can be given (the same limit the option field used to carry).
local RENAME_MAX_LENGTH = 48

-- The popup draws a text field's typed text and its character counter in the SAME box, the counter
-- right-aligned inside it, so a long value runs under the counter. The text is cropped to a width that comes
-- off the pass's own style, so pulling that in by the counter's width leaves the counter its end of the field.
-- Every text field this mod raises carries the marker below, which is what picks it out of the options the
-- popup handler is handed. (Declared here, above the first function that reads them: a local read from a
-- function defined earlier in the chunk is a GLOBAL read, and a nil key there raises "table index is nil".)
local INPUT_FIELD_MARK = "loadout_vault_input_field"
local COUNTER_ROOM = 104

-- The popup both prompts that ask the player to type something are built from: the Rename button's new
-- name, and the Import Code button's code. It is the game's own text-entry popup - a field, one plain press
-- to take what was typed, and a cancel that closes it without doing anything. The handler answers the id it
-- gave the prompt inside the raising call, so the id is kept on the caller's own field.
local function ask_for_text(title, body, max_length, button_key, on_text, id_field)
	local event_manager = Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return false
	end

	local context = {
		title_text_unlocalized = title,
		description_text_unlocalized = body,
		options = {
			{
				template_type = "terminal_input_field",
				width = 512,
				max_length = max_length,
				-- Read by this mod's own hook, which is what leaves the character counter its own room.
				[INPUT_FIELD_MARK] = true,
				-- Localized by the popup handler itself, so it has to be a key the game already ships.
				keyboard_title = "loc_character_create_set_name_virtual_keyboard_title",
			},
			{
				-- A plain press, not the hold-to-press button: what was typed is taken by the press, so
				-- holding this button down would ask for the same thing twice.
				template_type = "terminal_button_small",
				text = mod:localize(button_key),
				no_localization = true,
				callback = on_text,
			},
			{
				text = mod:localize("popup_cancel"),
				no_localization = true,
				close_on_pressed = true,
				force_same_row = true,
			},
		},
	}

	pcall(event_manager.trigger, event_manager, "event_show_ui_popup", context, function (popup_id)
		mod[id_field] = popup_id
	end)

	return true
end

-- The Rename button: the game's own popup asks for the new name, and the name is confirmed before
-- anything is written - the same way Reapply and Delete confirm themselves - so a mistyped name costs a
-- press of Cancel rather than a lost label.
function mod.rename_backup_flow(entry)
	if not entry then
		return
	end

	local function answered(typed)
		-- A blank name is refused with the field still up, so there is somewhere to try again; otherwise the
		-- prompt stands down as the confirmation takes over, so the two are never up at once.
		if trimmed(typed) ~= "" then
			local popup_id = mod._rename_popup_id

			mod._rename_popup_id = nil
			mod.close_popup(popup_id)
		end

		mod.confirm_rename(entry, typed)
	end

	local opened = ask_for_text(mod:localize("popup_rename_title"), mod:localize("popup_rename_text", entry.name),
		RENAME_MAX_LENGTH, "popup_rename", answered, "_rename_popup_id")

	if not opened then
		notify_error("notify_rename_unavailable")
	end
end

-- The confirmation a typed name is answered with. A blank name is refused here rather than written, and
-- the confirmation names both the old and the new name so the press is made with the change in view.
function mod.confirm_rename(entry, typed)
	if not entry then
		return false
	end

	local name = trimmed(typed)

	if name == "" then
		notify_error("notify_rename_empty")

		return false
	end

	local function run()
		local ok = mod.rename_backup(entry.id, name)

		if mod._view then
			mod._view:refresh()
		end

		return ok
	end

	local event_manager = Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return run()
	end

	local _, can_ask = ask_to_confirm("popup_rename_confirm_title", "popup_rename_confirm_text", run,
		entry.name, name)

	if not can_ask then
		return run()
	end

	return true
end

-- ##### Codes ########################################################################################
--
-- A backup as one line of text: `LV3.<body>.<sum>` (LV2 is still readable), the body being short key/value fields joined by `~` and
-- the sum telling a whole code from a clipped one. A code carries what a backup is - its slots, its talent
-- points and which operative it was made for - so it travels between players and computers. Two things keep
-- it short: a uuid loses its hyphens, and the shared `node_` prefix of every talent name is written once.
local CODE_PREFIX = "LV3"
local CODE_VERSION = "3"
-- The field the code is pasted into has to take one whole: a pasted code is one long line of text.
local CODE_MAX_LENGTH = 8192

-- Everything a value may carry unescaped (ids, paths and the uuid alphabet); anything else is escaped, so
-- the body is one line with nothing in it that a copy and paste can break.
local function escape_field(text)
	return (tostring(text or ""):gsub("[^%w%-_/]", function (char)
		return string.format("%%%02x", string.byte(char))
	end))
end

local function unescape_field(text)
	return (tostring(text or ""):gsub("%%(%x%x)", function (hex)
		return string.char(tonumber(hex, 16))
	end))
end

local UUID_PATTERN = "^(%x%x%x%x%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x%x%x%x%x%x%x%x%x)$"

-- A gear id is a uuid: the hyphens are punctuation the reader can put back, so they are left out.
local function compact_id(text)
	local a, b, c, d, e = text:match(UUID_PATTERN)

	if a then
		return a .. b .. c .. d .. e
	end

	return text
end

local function expand_id(text)
	if #text ~= 32 or not text:match("^%x+$") then
		return text
	end

	return string.format("%s-%s-%s-%s-%s", text:sub(1, 8), text:sub(9, 12), text:sub(13, 16), text:sub(17, 20),
		text:sub(21, 32))
end

-- The front every name in a list shares (`node_` in front of every talent node's own uuid), written into
-- the code once rather than once per line.
local function shared_prefix(names)
	local first = names[1]

	if not first then
		return ""
	end

	local shared = #first

	for i = 2, #names do
		local other = names[i]
		local limit = math.min(shared, #other)
		local match = 0

		while match < limit and first:sub(match + 1, match + 1) == other:sub(match + 1, match + 1) do
			match = match + 1
		end

		shared = match

		if shared == 0 then
			break
		end
	end

	return first:sub(1, shared)
end

-- A small rolling sum, printed in hex. It is not security: it is what tells a code that survived the trip
-- from one that lost its tail on the way.
local function code_sum(text)
	local sum = 7

	for i = 1, #text do
		sum = (sum * 31 + string.byte(text, i)) % 65536
	end

	return string.format("%04x", sum)
end

-- A backup written out for a code. The fields are sorted so that the same backup always gives the same
-- code, whatever order the tables happen to be in.
function mod.export_code(entry)
	if type(entry) ~= "table" then
		return nil
	end

	local names, tiers = {}, {}

	for name, tier in pairs(entry.talents or {}) do
		local points,choice = selection_parts37(tier)
		if type(name)~="string" or name=="" or not points then return nil end
		names[#names+1]=name
		tiers[name]=tostring(points)..(choice~=nil and "|"..tostring(choice) or "")
	end

	table.sort(names)

	local shared = shared_prefix(names)

	local fields = {
		"v" .. CODE_VERSION,
		"c" .. escape_field(entry.archetype),
		-- A name is free text, so it is escaped like every other value rather than trusted to be clean.
		"n" .. escape_field(entry.name),
		"p" .. escape_field(entry.character_name),
		"b" .. escape_field(entry.talents_version),
	}

	if shared ~= "" then
		fields[#fields + 1] = "h" .. escape_field(shared)
	end

	local slots = {}

	for slot, id in pairs(entry.slots or {}) do
		if type(slot) == "string" and type(id) == "string" and id ~= "" then
			slots[#slots + 1] = string.format("s%s=%s", slot, escape_field(compact_id(id)))
		end
	end

	table.sort(slots)

	for i = 1, #slots do
		fields[#fields + 1] = slots[i]
	end

	for i = 1, #names do
		fields[#fields + 1] = string.format("t%s=%s", escape_field(names[i]:sub(#shared + 1)), tiers[names[i]])
	end

	local body = table.concat(fields, "~")

	return string.format("%s.%s.%s", CODE_PREFIX, body, code_sum(body))
end

-- A code that carried nothing at all is not a backup, whatever its checksum says.
local function accept_code(decoded)
	if not next(decoded.slots) and not next(decoded.talents) then
		return nil, "notify_code_bad"
	end

	return decoded
end

local function decode_body(body, sum, expected_version)
	if code_sum(body) ~= sum then
		return nil, "notify_code_damaged"
	end

	local decoded = { slots = {}, talents = {} }
	local shared = ""
	local seen_version

	for field in body:gmatch("[^~]+") do
		local key = field:sub(1, 1)
		local value = field:sub(2)

		if key == "v" then
			seen_version = unescape_field(value)
		elseif key == "c" then
			local text = unescape_field(value)

			decoded.archetype = text ~= "" and text or nil
		elseif key == "n" then
			decoded.name = unescape_field(value)
		elseif key == "p" then
			local text = unescape_field(value)

			decoded.character_name = text ~= "" and text or nil
		elseif key == "b" then
			local text = unescape_field(value)

			decoded.talents_version = text ~= "" and text or nil
		elseif key == "h" then
			shared = unescape_field(value)
		elseif key == "s" then
			local slot, id = value:match("^([%w_]+)=(.*)$")

			if slot and id ~= "" then
				decoded.slots[slot] = expand_id(unescape_field(id))
			end
		elseif key == "t" then
			local name,tier,choice
			if expected_version=="3" then name,tier,choice=value:match("^(.*)=(%d+)|(%d+)$") end
			if not name then name,tier=value:match("^(.*)=(%d+)$") end
			if not name then return nil,"notify_code_damaged" end
			local full=shared..unescape_field(name)
			local selection=choice and {tier=tonumber(tier),choice=tonumber(choice)} or tonumber(tier)
			if full=="" or decoded.talents[full]~=nil or not selection_parts37(selection) then return nil,"notify_code_damaged" end
			decoded.talents[full]=selection
		end
	end

	if seen_version == nil then
		return nil, "notify_code_damaged"
	end

	if seen_version ~= expected_version then
		return nil, "notify_code_version"
	end

	return accept_code(decoded)
end

-- A code read back into the pieces a backup is made of. Answers the pieces, or nil and the localization
-- key of the reason it could not be read.
function mod.decode_code(text)
	if type(text) ~= "string" then
		return nil, "notify_code_empty"
	end

	-- What arrives carries whatever whitespace the paste picked up around it.
	local code = trimmed(text)

	if code == "" then
		return nil, "notify_code_empty"
	end

	if #code>CODE_MAX_LENGTH then return nil,"notify_code_bad" end
	local prefix, body, sum = code:match("^([%w]+)%.([^%.]+)%.(%x+)$")

	if not prefix then
		return nil, "notify_code_bad"
	end

	if prefix == CODE_PREFIX then
		return decode_body(body, sum, CODE_VERSION)
	elseif prefix=="LV2" then
		return decode_body(body,sum,"2")
	end

	return nil, "notify_code_version"
end

-- The game's own clipboard, so an exported code can be pasted anywhere. Answers false when the engine has
-- no clipboard at all, which is what the code file under the game's own folder is for.
function mod.copy_to_clipboard(text)
	local clipboard = rawget(_G, "Clipboard")

	if type(text) ~= "string" or text == "" then
		return false
	end

	if type(clipboard) ~= "table" or type(clipboard.put) ~= "function" then
		return false
	end

	local ok, put = pcall(clipboard.put, text)

	return ok and put and true or false
end

local function code_file_path()
	local appdata = os.getenv and os.getenv("APPDATA")

	if appdata then
		return appdata .. "\\Fatshark\\Darktide\\loadout_vault_codes.txt"
	end

	return "./../mods/loadout_vault/loadout_vault_codes.txt"
end

-- Written as well as copied: the clipboard is the quick way out, the file is what is left without it.
local function append_code_file(name, code)
	local lua_io = type(Mods) == "table" and Mods.lua and Mods.lua.io

	if type(lua_io) ~= "table" or type(lua_io.open) ~= "function" then
		return false
	end

	local ok, file = pcall(lua_io.open, code_file_path(), "a")

	if not ok or not file then
		return false
	end

	local stamp = os.date and os.date("!%Y-%m-%d %H:%M:%S") or ""

	pcall(function()
		file:write(string.format("--- %s  %s\n%s\n\n", stamp, name, code))
		file:close()
	end)

	return true
end

-- The Export Code button: a code for the selected backup, on the clipboard and in the mod's code file.
function mod.export_flow(entry)
	if not entry then
		notify_error("notify_pick_backup")

		return false
	end

	local code = mod.export_code(entry)

	if not code then
		notify_error("notify_export_failed")

		return false
	end

	local copied = mod.copy_to_clipboard(code)
	local written = append_code_file(entry.name or "", code)

	log("exported backup %d as a %d character code (clipboard=%s, file=%s)", entry.id, #code, tostring(copied),
		tostring(written))

	if copied then
		notify("notify_exported", entry.name, #code)
	elseif written then
		notify("notify_exported_file", entry.name, code_file_path())
	else
		notify_error("notify_export_failed")
	end

	return true
end

-- A code carries the class it was exported from, and its ids only mean anything to that class: the slots are
-- that class's weapons and the talent names are its nodes. Answers the two labels when it is the wrong class.
local function code_class_clash(decoded)
	local code_name = decoded.archetype

	if type(code_name) ~= "string" or code_name == "" then
		return nil
	end

	local profile = player_profile(local_player())
	local current_name = profile and profile.archetype and profile.archetype.name

	if type(current_name) ~= "string" or current_name == "" or current_name == code_name then
		return nil
	end

	return mod.archetype_label(code_name), mod.archetype_label(current_name)
end

-- A code pasted into the import prompt becomes a new backup of its own: nothing of the operative's current
-- loadout is touched until it is reapplied.
function mod.import_backup(text)
	local decoded, reason = mod.decode_code(text)

	if not decoded then
		notify_error(reason or "notify_code_bad")

		return false
	end

	local code_class = code_class_clash(decoded)

	if code_class then
		notify_error("notify_code_class", code_class)

		return false
	end

	local vault = mod.vault()

	if not vault then
		notify_error("notify_no_save")

		return false
	end

	local name = trimmed(decoded.name or "")
	local entry = {
		id = vault.next_index,
		name = name ~= "" and name or mod:localize("code_default_name"),
		created_at = os.time and os.time() or 0,
		archetype = decoded.archetype,
		character_name = decoded.character_name,
		slots = decoded.slots,
		talents = next(decoded.talents) and decoded.talents or nil,
		talents_version = decoded.talents_version,
	}

	vault.next_index = vault.next_index + 1

	table.insert(vault.entries, 1, entry)
	mod.trim_backups(vault)
	queue_save()

	log("imported backup %d (%s, %d items, %d talent points)", entry.id, tostring(entry.name),
		mod.entry_gear_count(entry), mod.entry_talent_count(entry))
	notify("notify_imported", entry.name)

	-- The prompt has done its job, so it stands down; a refused code leaves it up, for the next attempt.
	mod.close_import_prompt()

	if mod._view then
		mod._view:refresh()
	end

	return true
end

-- Closes a popup the mod raised, by its own id: the handler's own close path is a press on a button that
-- asks for it, which is not what a finished job or a hand-over to another popup is.
function mod.close_popup(popup_id)
	if not popup_id then
		return false
	end

	local event_manager = Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return false
	end

	return pcall(event_manager.trigger, event_manager, "event_remove_ui_popup", popup_id)
end

-- Closes the import prompt the mod raised, once a code has landed in the vault.
function mod.close_import_prompt()
	local popup_id = mod._import_popup_id

	mod._import_popup_id = nil

	return mod.close_popup(popup_id)
end

-- The Import Code button: the game's own prompt, which is what pastes the code (far too long to type).
-- Pulls a text field's own box in so the character counter the popup draws beside it has room of its own.
local function reserve_counter_room(popup_handler, options)
	if type(options) ~= "table" then
		return
	end

	for i = 1, #options do
		local option = options[i]

		if type(option) == "table" and option[INPUT_FIELD_MARK] then
			local widgets = popup_handler and popup_handler._content_widgets
			local widget = widgets and widgets[i]
			local style = widget and widget.style and widget.style.display_text

			if type(style) == "table" and type(style.size_addition) == "table" then
				style.size_addition[1] = (style.size_addition[1] or 0) - COUNTER_ROOM
			end

			return
		end
	end
end

-- The game builds every popup's widgets in one place, so the text box is pulled in from a hook on that
-- call. It bothers only the options the marker is on, and stands down when the handler is not where it is
-- expected.
local function install_input_field_fix()
	local handler_class = CLASS and CLASS.ConstantElementPopupHandler

	if type(handler_class) ~= "table" or type(handler_class._create_popup_content) ~= "function" then
		log_warning("the popup handler was not found, so the text fields keep the game's own text box")

		return
	end

	mod:hook_safe(handler_class, "_create_popup_content", function (self, options)
		reserve_counter_room(self, options)
	end)

	log("the text fields leave room for their character counter")
end

-- A layout with nothing to draw hands the widget builder an empty list of passes, which it turns into a
-- definition with neither a content table nor a pass list - so the build raises, first on the clone of the one
-- and then on the walk of the other, and everything that pass was drawing stops there. An empty table in each
-- is all it is missing: a widget with no passes draws nothing, which is what an empty list asked for. The swap
-- is on the module itself rather than a hook, because it runs for every widget the game builds anywhere.
local widget_guard_installed = false

local function install_widget_guard()
	mod:hook_require(UI_WIDGET_PATH, function (ui_widget)
		if widget_guard_installed or type(ui_widget) ~= "table" then
			return
		end

		local init = ui_widget.init

		if type(init) ~= "function" then
			log_warning("the widget builder was not found, so an empty preview layout keeps raising")

			return
		end

		widget_guard_installed = true

		ui_widget.init = function (name, widget_definition)
			if type(widget_definition) == "table" then
				if widget_definition.content == nil then
					widget_definition.content = {}
				end

				if widget_definition.passes == nil then
					widget_definition.passes = {}
				end
			end

			return init(name, widget_definition)
		end

		log("a widget made from an empty preview layout no longer raises")
	end)
end

function mod.import_flow()
	local opened = ask_for_text(mod:localize("popup_import_title"), mod:localize("popup_import_text"),
		CODE_MAX_LENGTH, "popup_import", function (typed)
			mod.import_backup(typed)
		end, "_import_popup_id")

	if not opened then
		notify_error("notify_code_unavailable")

		return false
	end

	return true
end

-- ##### Startup ######################################################################################

local function register_view()
	install_view_and_report()
end

log("script loaded (open_vault=%s, register_view=%s, io_dofile=%s)", type(mod.open_vault),
	type(mod.register_view), type(mod.io_dofile))

function mod.on_all_mods_loaded()
	register_view()
	install_input_field_fix()
	install_widget_guard()
end

-- The view handler does not exist while the mods are still loading, so the install is retried until it
-- lands. A state change is a cheap moment to look, and the reporting only fires when it changes.
function mod.on_game_state_changed(status)
	if status ~= "enter" then
		return
	end

	-- Input devices can change with the session, so the resolved key is thrown away.
	mod._key_cache = nil

	if not view_is_known() then
		install_view_and_report()
	end
end

function mod.on_disabled()
	if Managers.ui and Managers.ui:view_active(VIEW_NAME) then
		Managers.ui:close_view(VIEW_NAME)
	end
end
