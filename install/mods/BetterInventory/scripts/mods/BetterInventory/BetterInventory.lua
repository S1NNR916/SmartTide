local mod = get_mod("BetterInventory")
if type(mod.info)=="function" then mod:info("NEXT68.1_SOURCE_ID release=SMARTFAMILY_NEXT68.1 source_sha256=28dac841fb7b269269b7b9eae756df99efcf186d99424fbf00e08bbd46c9fd7e revision=18 build=R9_SMM_143_FIX_B18") end
-- Favorite provenance is trusted only during this observed runtime. Favorites
-- may have been edited while the mod was absent; old certificates are not proof
-- of user consent. This clears metadata only, never an item's Favorite flag.
mod:set("_betterinventory_auto_favorites_next28",{},false)


-- NEXT28 preserves already explicit automatic-cleanup consent. New settings
-- remain DRY_RUN and do not enable automatic deletion or change the outer mode.
if mod:get("_cleanup_safety_mode_migrated_next28")~=true then
    if mod:get("enable_experimental_quick_discard")==true and mod:get("quick_discard_mode")=="automatic" then
        mod:set("quick_discard_safety_mode_next28",mod:get("quick_discard_skip_automatic_confirmation")==true and "AUTO_SAFE" or "CONFIRM_BATCH",false)
    end
    mod:set("_cleanup_safety_mode_migrated_next28",true,false)
end


-- Local max-roll Automatic Curio Buyer profile.
-- Applied once so existing unrelated BetterInventory/DMF settings remain untouched.
-- Health 21%, Toughness 17%, Stamina +3 and Wounds +1 are the only enabled
-- primary-stat targets. Item-level filtering is disabled so the primary roll is
-- the only quality threshold. Existing per-character/class selection and the
-- owned-target cap are intentionally preserved.
local CURIO_MAX_ROLL_PROFILE_MARKER = "_automatic_curio_maxroll_21_17_3_1_v1"

local function apply_curio_max_roll_profile_once()
	if mod:get(CURIO_MAX_ROLL_PROFILE_MARKER) == true then
		return
	end

	-- Configure all filters first; enable acquisition last so a runtime refresh
	-- can never observe a partially configured profile.
	mod:set("automatic_curio_buy_health", true, false)
	mod:set("automatic_curio_min_health", 21, false)
	mod:set("automatic_curio_buy_toughness", true, false)
	mod:set("automatic_curio_min_toughness", 17, false)
	mod:set("automatic_curio_buy_stamina", true, false)
	mod:set("automatic_curio_min_stamina", 3, false)
	mod:set("automatic_curio_buy_wounds", true, false)
	mod:set("automatic_curio_min_item_level", 0, false)
	mod:set("enable_automatic_curio_acquisition", true, false)
	mod:set(CURIO_MAX_ROLL_PROFILE_MARKER, true, false)
end

apply_curio_max_roll_profile_once()

-- V4.5.9: progressive Curio migration. Earlier modpack releases intentionally
-- filtered Health/Toughness/Stamina at their maximum rolls. The new policy keeps
-- the best three fallbacks per primary stat and upgrades them over time, so those
-- old maxima must no longer suppress candidates such as +13 Toughness. Migrate
-- only the exact legacy values; custom lower thresholds remain untouched.
local CURIO_PROGRESSIVE_PROFILE_MARKER = "_automatic_curio_progressive_top3_v459"

local function apply_curio_progressive_profile_once()
	if mod:get(CURIO_PROGRESSIVE_PROFILE_MARKER) == true then
		return
	end

	if tonumber(mod:get("automatic_curio_min_health")) == 21 then
		mod:set("automatic_curio_min_health", 0, false)
	end
	if tonumber(mod:get("automatic_curio_min_toughness")) == 17 then
		mod:set("automatic_curio_min_toughness", 0, false)
	end
	if tonumber(mod:get("automatic_curio_min_stamina")) == 3 then
		mod:set("automatic_curio_min_stamina", 0, false)
	end

	-- This modpack policy is explicitly three active/progressive copies per primary
	-- stat. Endgame GodRoll collection still caps each aesthetic variant at three.
	mod:set("automatic_curio_owned_target_per_stat", 3, false)
	mod:set(CURIO_PROGRESSIVE_PROFILE_MARKER, true, false)
end

apply_curio_progressive_profile_once()

-- OFFLINE59 supersedes the former manual-only rarity policy.
mod:info("CURIO verified_owned_rarity_only=true automatic_trait_mutations=false; OFFLINE60 account_power_waves=100/200/300/400/500/20 dedicated_fodder=global_priority_scan")

-- HOTFIX51: one-time migration to the explicitly approved collection target.
-- Saved preferences changed after the migration remain under the user's control.
local CURIO51_POLICY_ONCE = "_automatic_curio_policy_applied_hf51"
if mod:get(CURIO51_POLICY_ONCE) ~= true then
    mod:set("automatic_curio_owned_target_per_stat", 3, false)
    mod:set("automatic_curio_buy_wounds", true, false)
    mod:set(CURIO51_POLICY_ONCE, true, false)
end

-- Local BestDump / GodRoll lifecycle profile. V4.3.9 migrates once to the
-- fail-closed collection policy: exact-Mk GodRoll buying, mandatory Favorite,
-- optional free better-non-GodRoll equip, Mastery-before-discard surplus handling
-- and the resource-reserve-aware GodRoll rarity upgrader.
local BESTDUMP_GODROLL_PROFILE_MARKER = "_automatic_curio_bestdump_weapon_lifecycle_v439"

local function apply_bestdump_godroll_profile_once()
	if mod:get(BESTDUMP_GODROLL_PROFILE_MARKER) == true then
		return
	end

	mod:set("automatic_curio_godroll_enabled", true, false)
	mod:set("automatic_curio_godroll_favorite", true, false)
	mod:set("automatic_curio_godroll_cleanup_weaker_copies", true, false)
	mod:set("automatic_curio_godroll_auto_equip_better_non_godroll", true, false)
	mod:set(BESTDUMP_GODROLL_PROFILE_MARKER, true, false)
end

apply_bestdump_godroll_profile_once()

-- HOTFIX37: explicit old-to-new Curio full perk replication; preserves settings.
mod:info("CURIO37 HOTFIX37 build=4.7.10.77 copy=old-perks-all3-to-new-T4 before-equip native-serial-budget-preflight core=HOTFIX36")

-- V4.5.7: enable the new conservative GodRoll auto-Empower queue once for
-- existing installs. The marker makes this a one-time migration; after that the
-- user can disable the checkbox normally without it being forced back on.
local GODROLL_AUTO_EMPOWER_PROFILE_MARKER = "_automatic_curio_godroll_auto_empower_v457"

local function apply_godroll_auto_empower_once()
	if mod:get(GODROLL_AUTO_EMPOWER_PROFILE_MARKER) == true then
		return
	end
	mod:set("automatic_curio_godroll_auto_empower", true, false)
	mod:set(GODROLL_AUTO_EMPOWER_PROFILE_MARKER, true, false)
end

apply_godroll_auto_empower_once()

-- V4.5.11: repair installs where the old one-shot profile marker had already
-- been written but the shared acquisition master was later persisted as false.
-- The GodRoll/Active-Best/Progressive-Curio scheduler is intentionally hosted
-- under this master switch, so a false value prevents every Armoury scan and
-- inventory lifecycle pass. Re-arm the modpack automation profile once; after
-- this migration the user can still disable the checkbox normally.
local AUTOMATION_MASTER_REARM_MARKER = "_automatic_inventory_optimizer_master_rearm_v4511"

local function rearm_automation_master_once()
	if mod:get(AUTOMATION_MASTER_REARM_MARKER) == true then
		return
	end

	mod:set("enable_automatic_curio_acquisition", true, false)
	mod:set("automatic_curio_godroll_enabled", true, false)
	mod:set("automatic_curio_godroll_cleanup_weaker_copies", true, false)
	mod:set("automatic_curio_godroll_auto_equip_better_non_godroll", true, false)
	mod:set("automatic_curio_godroll_auto_empower", true, false)
	mod:set("automatic_curio_rescan_on_store_refresh", true, false)
	mod:set(AUTOMATION_MASTER_REARM_MARKER, true, false)
end

rearm_automation_master_once()


local function no_op_module(module, module_name, defaults)
	if type(module) == "table" then
		return module
	end

	mod:error("Failed to load %s; its features are disabled until the next successful reload.", module_name)

	return setmetatable({}, {
		__index = function(fallback, key)
			local default_value = defaults and defaults[key]
			local default_function

			if type(default_value) == "function" then
				default_function = default_value
			else
				default_function = function()
					return default_value
				end
			end

			rawset(fallback, key, default_function)

			return default_function
		end,
	})
end

local CraftingMechanicusModifyView = require("scripts/ui/views/crafting_mechanicus_modify_view/crafting_mechanicus_modify_view")
local CreditsVendorView = require("scripts/ui/views/credits_vendor_view/credits_vendor_view")
local MainMenuView = require("scripts/ui/views/main_menu_view/main_menu_view")
local InventoryView = require("scripts/ui/views/inventory_view/inventory_view")
local InventoryViewContentBlueprints = require("scripts/ui/views/inventory_view/inventory_view_content_blueprints")
local InventoryBackgroundView = require("scripts/ui/views/inventory_background_view/inventory_background_view")
local ItemGridViewBase = require("scripts/ui/views/item_grid_view_base/item_grid_view_base")
local ItemGridViewBaseDefinitions = require("scripts/ui/views/item_grid_view_base/item_grid_view_base_definitions")
local InventoryWeaponsView = require("scripts/ui/views/inventory_weapons_view/inventory_weapons_view")
local ViewElementGrid = require("scripts/ui/view_elements/view_element_grid/view_element_grid")
local ItemBlueprintGenerator = require("scripts/ui/view_content_blueprints/item_blueprints")
local Text = require("scripts/utilities/ui/text")
local BaseView = require("scripts/ui/views/base_view")
local UIProfileSpawner = require("scripts/managers/ui/ui_profile_spawner")
local GearService = require("scripts/managers/data_service/services/gear_service")
local VendorInteractionViewBase = require("scripts/ui/views/vendor_interaction_view_base/vendor_interaction_view_base")
local VendorViewBase = require("scripts/ui/views/vendor_view_base/vendor_view_base")
local Layout = mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_layout")

if type(Layout) ~= "table" then
	mod:error("Failed to load BetterInventory_layout.lua; BetterInventory hooks are disabled until the next successful reload.")

	return
end

local ProfileSpawnerCompatibility = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_profile_spawner_compatibility"), "BetterInventory_profile_spawner_compatibility.lua", {
	install = false,
})

local CharacterOverview = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_character_overview"), "BetterInventory_character_overview.lua", {
	content_revision = function()
		return nil, nil, nil, nil, nil, -1, -1, -1, -1
	end,
	identity = function()
		return
	end,
	changed = function(previous_item, current_item)
		return previous_item ~= current_item
	end,
	build_model = function(item, category, options)
		return {
			category = category,
			empty = item == nil,
			selected = options and options.selected == true or false,
			widget_type = options and options.widget_type,
		}
	end,
	clear_derived_content = function()
		return false
	end,
})
local FeatureDomains = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_feature_domains"), "BetterInventory_feature_domains.lua", {
	markers = {
		invalidate_grid = function()
			return false
		end,
		track_grid = function()
			return false
		end,
		update = function()
			return 0
		end,
	},
})

local Capabilities = mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")

if type(Capabilities) ~= "table" or type(Capabilities.registry_refresh_required) ~= "function" then
	Capabilities = {
		mutation = function()
			return "unavailable", "method unavailable"
		end,
		registry_refresh_required = function()
			return true, "unavailable", "method unavailable"
		end,
	}
end

local Features = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_features"), "BetterInventory_features.lua", {
	quick_discard_candidates = function() return {} end,
	quick_discard_candidates_from_items = function() return {} end,
})
local CurioAcquisition = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_acquisition"), "BetterInventory_curio_acquisition.lua", {
	character_slots = function() return {} end,
	known_profiles = function() return {} end,
})
local FavoriteIntegration = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_favorite_integration"), "BetterInventory_favorite_integration.lua", {
	apply_auto_crafter_color = function() return false end,
	favorite_purchase_items = function() return 0 end,
})
local ItemCustomization = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_item_customization"), "BetterInventory_item_customization.lua")
local SearchUI = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_search_ui"), "BetterInventory_search_ui.lua")
local SearchHooks = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_search_hooks"), "BetterInventory_search_hooks.lua")
-- This release assigns automated disposal to Lifecycle. Generic quick
-- discard keeps its independent settings and receives no automatic opt-in.
if mod:get("_betterinventory_profile32_applied")~=true then
    mod:set("enable_automatic_curio_acquisition",true,false)
    mod:set("automatic_curio_godroll_enabled",true,false)
    mod:set("automatic_curio_godroll_cleanup_weaker_copies",true,false)
    mod:set("automatic_curio_allow_manual_preset_migration31",true,false)
    mod:set("automatic_non_godroll_migration32",true,false)
    mod:set("h40_auto_craft117_enabled",true,false)
    mod:set("_betterinventory_profile32_applied",true,false)
end

-- OFFLINE59: apply only the newly authorized policy defaults once, even on
-- previously initialized profile32 installations. Do not reset unrelated settings.
if mod:get("_betterinventory_policy59_applied")~=true then
    mod:set("automatic_non_godroll_migration32",true,false)
    mod:set("automatic_curio_allow_manual_preset_migration31",true,false)
    mod:set("automatic_curio_consecrate_transcendent",true,false)
    mod:set("automatic_curio_complete_final_t4",false,false)
    mod:set("_betterinventory_policy59_applied",true,false)
end

local RuntimeLifecycle = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_runtime_lifecycle"), "BetterInventory_runtime_lifecycle.lua")
local CustomTier = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_custom_tier"), "BetterInventory_custom_tier.lua", {
	install = function() return false end,
	on_disabled = function() end,
	on_setting_changed = function() return false end,
	refresh = function() return false end,
})
CustomTier.install = type(CustomTier.install) == "function" and CustomTier.install or function() return false end
CustomTier.on_disabled = type(CustomTier.on_disabled) == "function" and CustomTier.on_disabled or function() end
CustomTier.on_setting_changed = type(CustomTier.on_setting_changed) == "function" and CustomTier.on_setting_changed or function() return false end
CustomTier.refresh = type(CustomTier.refresh) == "function" and CustomTier.refresh or function() return false end
CustomTier.set_background_owner_provider = type(CustomTier.set_background_owner_provider) == "function" and CustomTier.set_background_owner_provider or function() end
local GodStatCheckerIntegration = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_god_stat_checker_integration"), "BetterInventory_god_stat_checker_integration.lua", {
	install = function() return false end,
	god_stat_checker_owns_background = function() return false end,
	is_active = function() return false end,
	on_disabled = function() end,
	on_enabled = function() return false end,
	on_setting_changed = function() return false end,
	on_settings_reset = function() return false end,
})
GodStatCheckerIntegration.install = type(GodStatCheckerIntegration.install) == "function" and GodStatCheckerIntegration.install or function() return false end
GodStatCheckerIntegration.god_stat_checker_owns_background = type(GodStatCheckerIntegration.god_stat_checker_owns_background) == "function" and GodStatCheckerIntegration.god_stat_checker_owns_background or function() return false end
GodStatCheckerIntegration.is_active = type(GodStatCheckerIntegration.is_active) == "function" and GodStatCheckerIntegration.is_active or function() return false end
GodStatCheckerIntegration.on_disabled = type(GodStatCheckerIntegration.on_disabled) == "function" and GodStatCheckerIntegration.on_disabled or function() end
GodStatCheckerIntegration.on_enabled = type(GodStatCheckerIntegration.on_enabled) == "function" and GodStatCheckerIntegration.on_enabled or function() return false end
GodStatCheckerIntegration.on_setting_changed = type(GodStatCheckerIntegration.on_setting_changed) == "function" and GodStatCheckerIntegration.on_setting_changed or function() return false end
GodStatCheckerIntegration.on_settings_reset = type(GodStatCheckerIntegration.on_settings_reset) == "function" and GodStatCheckerIntegration.on_settings_reset or function() return false end
CustomTier.set_background_owner_provider(GodStatCheckerIntegration)
local EquipmentPersistence = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_equipment_persistence"), "BetterInventory_equipment_persistence.lua")
local SettingsRegistry = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_settings"), "BetterInventory_settings.lua", {
	should_refresh_dependencies = function() return true end,
})
local Diagnostics = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_diagnostics"), "BetterInventory_diagnostics.lua")
local WeaponOptionsPanel = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_weapon_options_panel"), "BetterInventory_weapon_options_panel.lua", {
	prepare_layout = function(_, _, layout)
		return layout, false
	end,
})
local AutoCrafter = mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_auto_crafter")

if type(AutoCrafter) ~= "table" then
	AutoCrafter = {}
end

local AccountMutationGuard = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_account_mutation_guard"), "BetterInventory_account_mutation_guard.lua", {
	configure = function() end,
	install_hooks = function() return false end,
	with_owned_call = function(callback) return callback() end,
})
AccountMutationGuard.configure = type(AccountMutationGuard.configure) == "function" and AccountMutationGuard.configure or function() end
AccountMutationGuard.install_hooks = type(AccountMutationGuard.install_hooks) == "function" and AccountMutationGuard.install_hooks or function() return false end
AccountMutationGuard.with_owned_call = type(AccountMutationGuard.with_owned_call) == "function" and AccountMutationGuard.with_owned_call or function(callback) return callback() end

mod.auto_crafter_hud_lines = function()
	return type(AutoCrafter.hud_lines) == "function" and AutoCrafter.hud_lines() or {}
end

mod.auto_crafter_hud_presentation = function()
	if type(AutoCrafter.hud_presentation) == "function" then
		return AutoCrafter.hud_presentation()
	end

	local lines = mod:auto_crafter_hud_lines()

	return #lines > 0 and table.concat(lines, "\n") or "", #lines, lines
end

local function hud_read_member(object, key)
	return object[key]
end

local auto_crafter_hud_bridge = {
	enabled = function()
		local mod_enabled = type(mod.is_enabled) ~= "function" or mod:is_enabled()

		return mod_enabled and mod:get("auto_crafter_enable") == true and mod:get("auto_crafter_show_status_hud") ~= false
	end,
	lines = function()
		return mod:auto_crafter_hud_lines()
	end,
	presentation = function()
		return mod:auto_crafter_hud_presentation()
	end,
	visible_context = function(view)
		local managers = rawget(_G, "Managers")
		local state = managers and managers.state
		local game_mode = state and state.game_mode
		local ok, mode = pcall(game_mode and game_mode.game_mode_name or function () end, game_mode)
		local class_ok, class_name = pcall(hud_read_member, view, "__class_name")
		local destroyed_ok, destroyed = pcall(hud_read_member, view, "_destroyed")
		local non_hub_brunt = ok and (mode == nil or mode == "shooting_range") and class_ok and class_name == "CreditsGoodsVendorView" and (not destroyed_ok or destroyed ~= true)

		if not ok or mode ~= "hub" and mode ~= "hub_singleplay" and not non_hub_brunt then
			return false
		end

		local party = managers and managers.party_immaterium
		local matchmaking_ok, matchmaking = pcall(party and party.is_in_matchmaking or function () return false end, party)

		return not matchmaking_ok or matchmaking ~= true
	end,
}

rawset(_G, "AutoCrafterHelperHudState", auto_crafter_hud_bridge)

local AutoCrafterViewStatusOverlay = mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/view_status_overlay")

if type(AutoCrafterViewStatusOverlay) == "table" and type(AutoCrafterViewStatusOverlay.install) == "function" then
	AutoCrafterViewStatusOverlay.install(mod, {
		base = BaseView,
		brunt = VendorViewBase,
		item_grid = ItemGridViewBase,
		inventory = InventoryView,
		vendor = VendorInteractionViewBase,
	})
end

if type(mod.register_hud_element) == "function" then
	mod:register_hud_element({
		class_name = "HudElementBetterInventoryAutoCrafter",
		filename = "BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/hud_element",
		use_hud_scale = true,
		visibility_groups = { "alive", "in_hub_view" },
	})
end

local function read_member(object, key)
	return object[key]
end

local function auto_crafter_read(object, key)
	if type(object) ~= "table" and type(object) ~= "userdata" then
		return nil
	end

	local ok, value = pcall(read_member, object, key)

	return ok and value or nil
end

local function auto_crafter_master_id(offer)
	local description = auto_crafter_read(offer, "description")
	local choices = auto_crafter_read(description, "lootChoices") or auto_crafter_read(description, "loot_choices")
	local choice = type(choices) == "table" and choices[1] or nil

	if type(choice) == "table" then
		return choice.masterId or choice.master_id or choice.id or choice.name
	end

	return choice or auto_crafter_read(description, "masterId") or auto_crafter_read(description, "master_id")
end

local function auto_crafter_same_id(left, right)
	return left ~= nil and right ~= nil and (left == right or tostring(left) == tostring(right))
end

local function auto_crafter_offer_matches(selected_offer, offer)
	local offer_id = auto_crafter_read(offer, "offerId") or auto_crafter_read(offer, "offer_id")
	local master_id = auto_crafter_master_id(offer)

	return auto_crafter_same_id(selected_offer.offer_id, offer_id) or selected_offer.offer_id == nil and auto_crafter_same_id(selected_offer.master_id, master_id)
end

local function auto_crafter_selected_offer_snapshot(view)
	local offer = auto_crafter_read(view, "_previewed_offer")
	if not offer then
		return nil
	end

	local tab_menu = auto_crafter_read(view, "_tab_menu_element")
	local tab_index
	if tab_menu and type(tab_menu.selected_index) == "function" then
		local ok, selected = pcall(tab_menu.selected_index, tab_menu)
		tab_index = ok and tonumber(selected) or nil
	end

	local tabs = auto_crafter_read(view, "_tabs_content")
	local tab = tab_index and type(tabs) == "table" and tabs[tab_index] or nil
	local slot_types = auto_crafter_read(tab, "slot_types")

	return {
		offer_id = auto_crafter_read(offer, "offerId") or auto_crafter_read(offer, "offer_id"),
		master_id = auto_crafter_master_id(offer),
		slot_type = type(slot_types) == "table" and slot_types[1] or nil,
		tab_index = tab_index,
	}
end

local function auto_crafter_select_offer(view, selected_offer)
	if not view or not selected_offer then
		return false, "selection_context_unavailable"
	end

	local native_offer
	local offers = auto_crafter_read(view, "_offers")

	if type(offers) == "table" then
		for _, offer in ipairs(offers) do
			if auto_crafter_offer_matches(selected_offer, offer) then
				native_offer = offer

				break
			end
		end
	end

	if not native_offer or type(view.focus_on_offer) ~= "function" then
		return false, not native_offer and "offer_not_in_native_store" or "focus_on_offer_unavailable", type(offers) == "table" and #offers or 0
	end

	local native_entry
	local layout = auto_crafter_read(view, "_offer_items_layout")

	if type(layout) == "table" then
		for _, entry in ipairs(layout) do
			local entry_offer = auto_crafter_read(entry, "offer")

			if entry_offer and auto_crafter_offer_matches(selected_offer, entry_offer) then
				native_entry = entry

				break
			end
		end
	end

	if not native_entry then
		return false, "offer_not_in_native_layout", type(layout) == "table" and #layout or 0
	end

	local tabs = auto_crafter_read(view, "_tabs_content")
	local target_tab_index = tonumber(selected_offer.tab_index)
	local native_item = auto_crafter_read(native_entry, "item")
	local native_slots = auto_crafter_read(native_item, "slots")

	if (selected_offer.slot_type or type(native_slots) == "table") and type(tabs) == "table" then
		for tab_index, tab in ipairs(tabs) do
			local slot_types = auto_crafter_read(tab, "slot_types")

			if type(slot_types) == "table" then
				for _, slot_type in ipairs(slot_types) do
					local native_slot_matches = false

					if type(native_slots) == "table" then
						for _, native_slot in ipairs(native_slots) do
							if native_slot == slot_type then
								native_slot_matches = true

								break
							end
						end
					end

					if slot_type == selected_offer.slot_type or native_slot_matches then
						target_tab_index = tab_index

						break
					end
				end
			end

			if target_tab_index then
				break
			end
		end
	end

	local tab_menu = auto_crafter_read(view, "_tab_menu_element")
	local selected_tab_index

	if tab_menu and type(tab_menu.selected_index) == "function" then
		local selected_ok, value = pcall(tab_menu.selected_index, tab_menu)

		if selected_ok then
			selected_tab_index = value
		end
	end

	if target_tab_index and selected_tab_index and target_tab_index ~= selected_tab_index then
		if type(view.cb_switch_tab) == "function" then
			local switch_ok = pcall(view.cb_switch_tab, view, target_tab_index, true)

			if not switch_ok then
				return false, "tab_switch_failed", selected_tab_index
			end
		else
			return false, "tab_switch_unavailable", selected_tab_index
		end

		return false, "tab_switch_pending", selected_tab_index
	end

	local focused_ok, focus_error = pcall(view.focus_on_offer, view, native_offer)

	if not focused_ok then
		return false, "focus_on_offer_failed", focus_error
	end

	local previewed_offer = auto_crafter_read(view, "_previewed_offer")
	local previewed_id = auto_crafter_read(previewed_offer, "offerId") or auto_crafter_read(previewed_offer, "offer_id")

	local selected = auto_crafter_same_id(selected_offer.offer_id, previewed_id) or selected_offer.offer_id == nil and auto_crafter_same_id(selected_offer.master_id, auto_crafter_master_id(previewed_offer))
	if not selected and type(view._preview_element) == "function" then
		local preview_ok, preview_error = pcall(view._preview_element, view, native_entry)

		if not preview_ok then
			return false, "preview_element_failed", preview_error
		end

		previewed_offer = auto_crafter_read(view, "_previewed_offer")
		previewed_id = auto_crafter_read(previewed_offer, "offerId") or auto_crafter_read(previewed_offer, "offer_id")
		selected = auto_crafter_same_id(selected_offer.offer_id, previewed_id) or selected_offer.offer_id == nil and auto_crafter_same_id(selected_offer.master_id, auto_crafter_master_id(previewed_offer))
	end

	if selected then
		return true
	end

	return false, "preview_not_confirmed", previewed_id
end

AutoCrafter.configure = type(AutoCrafter.configure) == "function" and AutoCrafter.configure or function()
	return false
end
AutoCrafter.on_brunt_view_ready = type(AutoCrafter.on_brunt_view_ready) == "function" and AutoCrafter.on_brunt_view_ready or function()
	return false
end
AutoCrafter.on_view_closed = type(AutoCrafter.on_view_closed) == "function" and AutoCrafter.on_view_closed or function()
	return false
end
AutoCrafter.on_context_exit = type(AutoCrafter.on_context_exit) == "function" and AutoCrafter.on_context_exit or function()
end
AutoCrafter.on_setting_changed = type(AutoCrafter.on_setting_changed) == "function" and AutoCrafter.on_setting_changed or function()
	return false
end
AutoCrafter.update = type(AutoCrafter.update) == "function" and AutoCrafter.update or function()
end
AutoCrafter.needs_update = type(AutoCrafter.needs_update) == "function" and AutoCrafter.needs_update or function()
	return false
end
AutoCrafter.shutdown = type(AutoCrafter.shutdown) == "function" and AutoCrafter.shutdown or function()
end
AutoCrafter.is_busy = type(AutoCrafter.is_busy) == "function" and AutoCrafter.is_busy or function()
	return false
end
AutoCrafter.snapshot = type(AutoCrafter.snapshot) == "function" and AutoCrafter.snapshot or function()
	return {}
end
AutoCrafter.interrupt_for_external_mutation = type(AutoCrafter.interrupt_for_external_mutation) == "function" and AutoCrafter.interrupt_for_external_mutation or function()
	return false
end

-- Public read-only bridge used by Smart Auto Penance. It prevents the penance
-- preset from pinning temporary Auto Crafter search/fodder weapons while a
-- purchase/upgrade workflow is still changing the account inventory.
mod.auto_crafter_is_busy = function()
	local ok, busy = pcall(AutoCrafter.is_busy)
	return ok and busy == true
end

mod.penance_read_conflict66 = function(write)
    return AccountMutationGuard.has_pending() or AutoCrafter.penance_conflict74(write==true)
        or (type(AccountMutationGuard.wallet_pending66)=="function" and AccountMutationGuard.wallet_pending66())
end

-- Shared optional starts only. Existing requests, receipts and native writes
-- never depend on this cooperative admission port.
mod.hub_work_ready74=function()
    local ui=Managers and Managers.ui
    if not ui or type(ui.get_current_sub_state_name)~="function" then return false end
    if ui:get_current_sub_state_name()~="GameplayStateRun" then return false end
    local gm=Managers and Managers.state and Managers.state.game_mode
    if not gm or type(gm.game_mode_name)~="function" then return false end
    local mode=gm:game_mode_name()
    if mode~="hub" and mode~="hub_singleplay" then return false end
    local progression=Managers and Managers.progression
    if not progression or type(progression.is_fetching_session_report)~="function" then return false end
    local ok,fetching=pcall(progression.is_fetching_session_report,progression)
    return ok and fetching==false
end
do
    local Promise75=require("scripts/foundation/utilities/promise")
    local Memory75=mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_memory_budget57")
    local queue,standalone,waiting104={},{},{}
    local cursor=0
    local function count(key,n)
        local stats=mod._bi_performance74
        if stats then stats[key]=(stats[key] or 0)+(n or 1) end
    end
    local function shared()
        local pa=type(get_mod)=="function" and get_mod("PenanceAdvisor") or nil
        return pa and pa:is_enabled() and pa.performance73 or nil
    end
    local function frame()
        local tm=Managers and Managers.time
        if tm and type(tm.time)=="function" then
            local ok,t=pcall(tm.time,tm,"main")
            if ok and type(t)=="number" and t==t and math.abs(t)<math.huge then return t,tm end
        end
    end
    local function menu_ready()
        local ui=Managers and Managers.ui
        return mod:get("automatic_curio_scan_operative_selection")==true and ui
            and type(ui.view_active)=="function" and ui:view_active("main_menu_view")==true
    end
    local function ready(menu)
        return mod.hub_work_ready74() or menu==true and menu_ready()
    end
    mod.background_ready75=ready
    local function schedule_time()
        local ok,v=pcall(function() return Application.time_since_launch() end)
        if ok and type(v)=="number" and v==v and v>=0 and v<math.huge then return v end
    end
    local function work_clock()
        if Application and type(Application.query_performance_counter)=="function"
            and type(Application.time_since_query)=="function" then
            local ok,h=pcall(Application.query_performance_counter)
            if ok and h~=nil then return h,"QPC" end
        end
        if os and type(os.clock)=="function" then
            local ok,t=pcall(os.clock);if ok and type(t)=="number" then return t,"OS_WORK" end
        end
        return nil,"COUNT_ONLY"
    end
    local function elapsed(handle,mode)
        local ok,v
        if mode=="QPC" then ok,v=pcall(Application.time_since_query,handle)
        elseif mode=="OS_WORK" then ok,v=pcall(os.clock);if ok and type(v)=="number" then v=(v-handle)*1000 end end
        if ok and type(v)=="number" and v==v and v>=0 and v<math.huge then return v end
    end
    mod.background_begin75=function()
        local t,tm=frame()
        -- In standalone mode only this update opens the fallback epoch.
        if t==nil or t~=standalone.frame or tm~=standalone.timer then
            standalone.frame=t;standalone.timer=tm;standalone.used=false
        end
        local now=mod.hub_work_ready74()
        if standalone.hub_ready~=now then standalone.hub_ready=now;count(now and "hub_ready75" or "hub_not_ready75") end
        local t=schedule_time()
        if not shared() and t and (not standalone.next_report or t>=standalone.next_report) then
            standalone.next_report=t+30
            local words={}
            for k,v in pairs(mod._bi_performance74 or {}) do if type(v)=="number" then words[#words+1]=k.."="..tostring(v) end end
            table.sort(words)
            mod:info("BETTERINVENTORY PERF75 scheduler=STANDALONE frame=%s count_limit=16 work_target_ms=3 %s",tostring(tm~=nil and "NATIVE_MAIN" or "UPDATE_FALLBACK"),table.concat(words," "))
        end
    end
    mod.penance_background_claim74=function(kind,menu)
        if not ready(menu) then return false end
        local perf=shared()
        if perf and type(perf.claim_external74)=="function" then
            local ok,allowed=pcall(perf.claim_external74,kind)
            if not ok then count("scheduler_error_denial75");return false end
            return allowed==true
        end
        if standalone.used~=false then return false end
        standalone.used=true;count("scheduler_standalone75");return true
    end
    mod.penance_background_start74=function()
        local perf=shared()
        if perf and perf.claimed and type(perf.atomic_start74)=="function" then
            local started,mode=perf.atomic_start74();return perf,started,mode
        end
    end
    mod.penance_background_end74=function(perf,kind,started,mode)
        if perf and perf.claimed==kind then perf.atomic_end74(kind,started,mode) end
    end
    local function finish(job,ok,value)
        local resolve,reject,promise=job.resolve,job.reject,job.promise
        if not resolve or not reject then return end
        local valid,menu=job.valid,job.menu
        job.thread=nil;job.valid=nil;job.run=nil;job.promise=nil
        job.resolve=nil;job.reject=nil
        -- Native cancellation is not rejection. Never run or settle a retired
        -- consumer, and do not cancel the shared upstream native request.
        if promise and not promise:is_pending() then count("response_invalidated75");return end
        if ok and type(value)=="table" and rawget(value,"is_promise") then
            if value:is_canceled() then
                ok=false;value="OPTIONAL_RESPONSE_NESTED_CANCELLED104"
            elseif value:is_pending() and promise then
                -- Native cancel clears callbacks without rejecting an assimilating
                -- parent. Observe this detached read in the SAME bounded pump.
                waiting104[#waiting104+1]={promise=promise,native=value,reject=reject,valid=valid,menu=menu}
                resolve(value)
                return
            end
        end
        count(ok and "response_completed75" or "response_invalidated75")
        -- Executor resolve assimilates nested native Promises, unlike :resolve.
        if ok then resolve(value) else reject(value) end
    end
    -- Promise callbacks only enqueue. Lua work runs in a separate coroutine
    -- resumed by the update owner, never across native Promise xpcall.
    mod.background_process75=function(kind,valid,run,menu)
        count("response_arrived75")
        if not ready(menu) then count("response_transition_rejected76");return Promise75.rejected("OPTIONAL_RESPONSE_NOT_READY76") end
        if #queue+#waiting104>=12 then count("response_queue_full75");return Promise75.rejected("OPTIONAL_RESPONSE_QUEUE_FULL75") end
        if not Memory75.admit(mod) then count("response_memory_hold75");return Promise75.rejected("OPTIONAL_RESPONSE_MEMORY_HOLD75") end
        if type(valid)~="function" or type(run)~="function" then return Promise75.rejected("OPTIONAL_RESPONSE_CONTRACT_UNKNOWN104") end
        local ok,current=pcall(valid)
        if not ok or not current then return Promise75.rejected("OPTIONAL_RESPONSE_CONTEXT_CHANGED75") end
        local job
        -- Native class.new(self, ...) forwards only ... to Promise.init.
        local promise=Promise75:new(function(resolve,reject)
            job={kind=kind,valid=valid,resolve=resolve,reject=reject,menu=menu==true,ops=0}
            job.thread=coroutine.create(function()
                return run(function()
                    job.ops=job.ops+1;count("response_rows75");count("response_rows_"..job.kind)
                    local ms=elapsed(job.clock,job.clock_mode)
                    -- Bound even when QPC is unavailable or frame-stable.
                    if job.ops>=16 or ms and ms>=3 then coroutine.yield() end
                end)
            end)
            queue[#queue+1]=job;count("response_queued75");count("response_queued_"..kind)
            local stats=mod._bi_performance74
            if stats then stats.response_active75=#queue;stats.response_peak75=math.max(stats.response_peak75 or 0,#queue) end
        end)
        if job then job.promise=promise end
        return promise
    end
    local function retire_waiting104(reason)
        for i=#waiting104,1,-1 do
            local w=table.remove(waiting104,i)
            if w.promise:is_pending() then w.reject(reason) end
            count("response_invalidated75")
        end
    end
    mod.background_pump75=function()
        if #queue==0 and #waiting104==0 then return end
        if not Memory75.admit(mod) then
            retire_waiting104("OPTIONAL_RESPONSE_MEMORY_HOLD75")
            for i=#queue,1,-1 do local job=table.remove(queue,i);finish(job,false,"OPTIONAL_RESPONSE_MEMORY_HOLD75") end
            cursor=0;count("response_memory_hold75")
            if mod._bi_performance74 then mod._bi_performance74.response_active75=0 end
            return
        end
        for i=#waiting104,1,-1 do
            local w=waiting104[i]
            local ok,valid=pcall(w.valid)
            if not w.promise:is_pending() then
                table.remove(waiting104,i)
                count(w.promise:is_fulfilled() and "response_completed75" or "response_invalidated75")
            elseif not ok or not valid or not ready(w.menu) or w.native:is_canceled() then
                table.remove(waiting104,i)
                w.reject(w.native:is_canceled() and "OPTIONAL_RESPONSE_NESTED_CANCELLED104" or "OPTIONAL_RESPONSE_CONTEXT_CHANGED75")
                count("response_invalidated75")
            end
        end
        -- Invalidate without a work grant. No obsolete response may pin an
        -- inventory/catalogue after its native owner or scan token disappears.
        for i=#queue,1,-1 do
            local job=queue[i];local ok,valid=pcall(job.valid)
            if not ok or not valid or not ready(job.menu) or not job.promise:is_pending() then
                table.remove(queue,i);finish(job,false,"OPTIONAL_RESPONSE_CONTEXT_CHANGED75")
            end
        end
        local stats=mod._bi_performance74
        if stats then stats.response_active75=#queue end
        local n=#queue
        if n==0 then cursor=0;return end
        local t=schedule_time()
        for i=1,n do
            local job=queue[i]
            if ready(job.menu) then
                if t and (not job.eligible_since or job.eligible_since>t) then job.eligible_since=t end
            else job.eligible_since=nil end
        end
        for offset=1,n do
            local i=(cursor+offset-1)%n+1;local job=queue[i]
            if ready(job.menu) and mod.penance_background_claim74(job.kind,job.menu) then
                local perf=shared();job.ops=0;job.clock,job.clock_mode=work_clock()
                count("response_resume75");count("response_resume_"..job.kind)
                if stats and t and job.eligible_since then
                    stats.response_wait_max_s75=math.max(stats.response_wait_max_s75 or 0,t-job.eligible_since)
                    local key="response_wait_max_"..job.kind
                    stats[key]=math.max(stats[key] or 0,t-job.eligible_since)
                end
                job.eligible_since=nil
                local ok,value
                if perf and perf.claimed==job.kind then ok,value=perf.resume(job.thread,job.kind)
                else
                    ok,value=coroutine.resume(job.thread)
                    local ms=elapsed(job.clock,job.clock_mode)
                    if ms and ms>0 then
                        count("standalone_measured75");count("standalone_sum_ms75",ms);count("standalone_measured_"..job.kind);count("standalone_sum_ms_"..job.kind,ms)
                        if stats then stats.standalone_max_ms75=math.max(stats.standalone_max_ms75 or 0,ms) end
                    else count("standalone_unmeasured75");count("standalone_unmeasured_"..job.kind) end
                end
                job.clock=nil
                if not ok or coroutine.status(job.thread)=="dead" then
                    table.remove(queue,i);cursor=i-1
                    local v_ok,valid=pcall(job.valid)
                    if not v_ok or not valid then finish(job,false,"OPTIONAL_RESPONSE_CONTEXT_CHANGED75")
                    else finish(job,ok,value) end
                    if stats then stats.response_active75=#queue end
                else cursor=i end
                return
            end
        end
        count("response_denied75")
    end
    mod.background_atomic75=function(kind,fn,...)
        local perf=shared()
        if perf and perf.claimed==kind then
            local start,mode=perf.atomic_start74()
            fn(...)
            perf.atomic_end74(kind,start,mode)
        else
            local h,mode=work_clock();fn(...)
            local ms=elapsed(h,mode)
            if ms and ms>0 then count("standalone_atomic_ms75",ms) else count("standalone_atomic_unmeasured75") end
        end
    end
    mod.background_cancel75=function()
        retire_waiting104("OPTIONAL_RESPONSE_CANCELLED75")
        for i=#queue,1,-1 do local job=table.remove(queue,i);finish(job,false,"OPTIONAL_RESPONSE_CANCELLED75") end
        cursor=0
        local stats=mod._bi_performance74;if stats then stats.response_active75=0 end
    end
end

-- Read-only native item views, shared across qualified consumers. Never a
-- completeness or ownership proof. Exact raw-row comparison permits reuse
-- across equivalent native deep copies; weak values never pin full item graphs.
do
    local MasterItems74=require("scripts/backend/master_items")
    local scope,serial,data_serial
    serial=0;data_serial=0
    mod.background_gear_serial75=function() return serial end
    mod.background_gear_mutation75=function() return data_serial end
    local stats={item_requests=0,item_reuse=0,item_materializations=0,
        item_miss_scope=0,item_miss_new=0,item_miss_weak=0,item_miss_override=0,item_miss_row=0,item_miss_bound=0,
        item_scope_context=0,item_scope_master=0,item_scope_generation=0,item_scope_mutation=0,item_cache_evictions=0,
        gear_refresh_events81=0,gear_mutation_events81=0}
    mod._bi_performance74=stats
    local function gear_event82(service,refresh_only,character_delete)
        if service~=(Managers and Managers.data_service and Managers.data_service.gear) then return end
        serial=serial+1
        if mod.craft_audit_invalidate81 then pcall(mod.craft_audit_invalidate81) end
        if refresh_only then stats.gear_refresh_events81=stats.gear_refresh_events81+1
        else
            data_serial=data_serial+1
            if scope then stats.item_scope_mutation=stats.item_scope_mutation+1 end
            scope=nil
            stats.gear_mutation_events81=stats.gear_mutation_events81+1
            if character_delete then stats.gear_character_delete82=(stats.gear_character_delete82 or 0)+1 end
        end
    end
    for _,method in ipairs({"on_gear_created","on_gear_updated","invalidate_gear_cache","reset"}) do
        if type(GearService[method])=="function" then
            local refresh_only=method=="invalidate_gear_cache"
            mod:hook_safe(GearService,method,function(service) gear_event82(service,refresh_only,false) end)
        end
    end
    -- A single owner for each native deletion event. The character path must
    -- capture legacy customization records before the native cache is changed.
    if type(GearService.on_gear_deleted)=="function" then
        mod:hook_safe(GearService,"on_gear_deleted",function(service,gear_id)
            gear_event82(service,false,false)
            mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
            local subscriber=rawget(ItemCustomization,"storage_gear_deleted82")
            if type(subscriber)=="function" and not pcall(subscriber,mod,gear_id) then
                mod:warning("BI82 gear deletion storage subscriber failed")
            end
        end)
    end
    if type(GearService.on_character_deleted)=="function" then
        mod:hook(GearService,"on_character_deleted",function(func,service,character_id,...)
            local before=rawget(ItemCustomization,"storage_character_before82")
            local after=rawget(ItemCustomization,"storage_character_after82")
            local ok,ids=false,nil
            if type(before)=="function" then ok,ids=pcall(before,mod,service,character_id) end
            func(service,character_id,...)
            gear_event82(service,false,true)
            if ok and type(after)=="function" then
                if not pcall(after,mod,ids) then mod:warning("BI82 character deletion storage subscriber failed") end
            elseif type(before)=="function" then mod:warning("BI82 character deletion storage observation failed") end
            -- Native 1.14.2 returns no values.
        end)
    end
    mod.background_gear_deletion_enable82=function()
        if type(mod.hook_enable)~="function" then return end
        if type(GearService.on_gear_deleted)=="function" then mod:hook_enable(GearService,"on_gear_deleted") end
        if type(GearService.on_character_deleted)=="function" then mod:hook_enable(GearService,"on_character_deleted") end
    end
    local function identity74(backend,save)
        local saved,account,b,s,auth=Capabilities.account_scope85()
        if account and b==backend and s==save then return account,saved,MasterItems74.get_cached_version(),auth end
    end
    -- Backend gear rows are plain JSON-like values. No signatures, clones or
    -- metamethods; unknown/deep/oversized rows simply use fresh materialization.
    local function equal_row76(a,b,depth,left)
        if a==b then return true,left end
        if depth>16 or left<1 then return false,-1 end
        if type(a)~="table" or type(b)~="table" or getmetatable(a)~=nil or getmetatable(b)~=nil then return false,left end
        for k,v in pairs(a) do
            left=left-1
            if left<0 or type(k)=="table" then return false,left end
            local same; same,left=equal_row76(v,rawget(b,k),depth+1,left)
            if not same then return false,left end
        end
        for k in pairs(b) do
            left=left-1
            if left<0 or rawget(a,k)==nil then return false,left end
        end
        return true,left
    end
    mod.penance_same_gear97=function(a,b)
        return equal_row76(a,b,0,4096)==true
    end
    mod.penance_resolve_item74=function(raw,id,copy_raw83)
        stats.item_requests=stats.item_requests+1
        local m=Managers;local backend=m and m.backend;local save=m and m.save
        local gear=m and m.data_service and m.data_service.gear
        local generation=mod.penance_inventory_generation67()
        local ok,account,saved,version,auth=false,nil,nil,nil,nil
        if backend and save and gear and generation~=nil then ok,account,saved,version,auth=pcall(identity74,backend,save) end
        if not ok or not account or not saved or account=="" or saved=="" or account=="default" or saved=="default" or version==nil
            or type(raw)~="table" or id==nil then
            scope=nil;stats.item_miss_scope=stats.item_miss_scope+1
            stats.item_materializations=stats.item_materializations+1
            if copy_raw83 and type(raw)=="table" then raw=table.clone(raw) end
            return MasterItems74.get_item_instance(raw,id)
        end
        if not scope or scope.backend~=backend or scope.save~=save or scope.auth~=auth or scope.env~=rawget(_G,"BACKEND_ENV") or scope.account~=account or scope.saved~=saved or scope.gear~=gear
            or scope.version~=version or scope.generation~=generation or scope.serial~=data_serial then
            if scope then
                if scope.backend~=backend or scope.save~=save or scope.auth~=auth or scope.env~=rawget(_G,"BACKEND_ENV") or scope.account~=account or scope.saved~=saved or scope.gear~=gear then
                    stats.item_scope_context=stats.item_scope_context+1
                elseif scope.version~=version then stats.item_scope_master=stats.item_scope_master+1
                elseif scope.serial~=data_serial then stats.item_scope_mutation=stats.item_scope_mutation+1
                else stats.item_scope_generation=stats.item_scope_generation+1 end
            end
            scope={backend=backend,save=save,auth=auth,env=rawget(_G,"BACKEND_ENV"),account=account,saved=saved,gear=gear,version=version,generation=generation,serial=data_serial,
                size=0,items=setmetatable({},{__mode="v"}),slots={},keys={},cursor=0}
        end
        local item=scope.items[id]
        if item and rawget(item,"__gear_id")==id and rawget(item,"__temp_overrides")==nil then
            local old=rawget(item,"__gear")
            local equal,left=equal_row76(old,raw,0,4096)
            if equal and (not copy_raw83 or old~=raw) then
                stats.item_reuse=stats.item_reuse+1
                if old~=raw then stats.item_equivalent76=(stats.item_equivalent76 or 0)+1 end
                return item
            end
            if left<0 then stats.item_miss_bound=stats.item_miss_bound+1
            else stats.item_miss_row=stats.item_miss_row+1 end
        elseif item then stats.item_miss_override=stats.item_miss_override+1
        elseif scope.slots[id] then stats.item_miss_weak=stats.item_miss_weak+1
        else stats.item_miss_new=stats.item_miss_new+1 end
        -- A borrowed native row is classification evidence only. Native
        -- MasterItems normalizes overrides in place; isolate every new item.
        if copy_raw83 then raw=table.clone(raw) end
        item=MasterItems74.get_item_instance(raw,id);stats.item_materializations=stats.item_materializations+1
        if type(item)=="table" and rawget(item,"__gear")==raw and rawget(item,"__gear_id")==id then
            -- Do not accumulate unbounded account inventory generations. At
            -- capacity evict the oldest bounded index; weak values can be collected.
            if not scope.slots[id] then
                local index
                if scope.size<1536 then
                    scope.size=scope.size+1;index=scope.size
                else
                    index=scope.cursor%1536+1;scope.cursor=index
                    local expired=scope.keys[index]
                    scope.items[expired]=nil;scope.slots[expired]=nil
                    stats.item_cache_evictions=stats.item_cache_evictions+1
                end
                scope.keys[index]=id;scope.slots[id]=index
            end
            scope.items[id]=item
        end
        return item
    end
end

mod.penance_wallet_generation74=function()
    if AccountMutationGuard.has_pending() or type(AccountMutationGuard.wallet_generation66)~="function"
        or (type(AccountMutationGuard.wallet_pending66)=="function" and AccountMutationGuard.wallet_pending66()) then return nil end
    return AccountMutationGuard.wallet_generation66()
end
mod.progression_mastery_tracks68=function(required)
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    if type(required)=='table' then return AccountMutationGuard.read_required_progression96(service,required) end
    return AccountMutationGuard.read_progression68(service)
end
mod.progression_requalify_tracks96=function(tracks,required)
    return AccountMutationGuard.qualify_required96(Managers and Managers.data_service and Managers.data_service.mastery,tracks,required)
end
mod.progression_track_reasons100=function(tracks)
    return AccountMutationGuard.progression_reasons100(tracks)
end
mod.progression_mastery_current101=function(tracks)
    return AccountMutationGuard.progression_current101(tracks)
end
mod.progression_mastery_read67=function(pattern)
    return AccountMutationGuard.read_claim63(Managers and Managers.data_service and Managers.data_service.mastery,pattern)
end
mod.penance_mastery_snapshot67=function(now)
    if type(AccountMutationGuard.penance_mastery_snapshot67)~="function" then return nil,"MASTERY_READ_PORT_UNKNOWN" end
    return AccountMutationGuard.penance_mastery_snapshot67(Managers and Managers.data_service and Managers.data_service.mastery,now)
end
mod.penance_mastery_invalidate67=function()
    if type(AccountMutationGuard.invalidate_mastery_snapshot67)=="function" then AccountMutationGuard.invalidate_mastery_snapshot67() end
end
mod.penance_inventory_generation67=function()
    return type(AccountMutationGuard.inventory_generation67)=="function" and AccountMutationGuard.inventory_generation67() or nil
end

mod.auto_crafter_snapshot = function()
	local ok, snapshot = pcall(AutoCrafter.snapshot)
	return ok and snapshot or {}
end

local CharacterOverviewUI = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_character_overview_ui"), "BetterInventory_character_overview_ui.lua", {
	configure = function()
		return nil
	end,
	install_hooks = function()
		return nil
	end,
	update_registered_views = function()
		return 0
	end,
	needs_update = function()
		return false
	end,
	constants = {},
})

CharacterOverviewUI.configure({
	mod = mod,
	Layout = Layout,
	CharacterOverview = CharacterOverview,
	FeatureDomains = FeatureDomains,
	Diagnostics = Diagnostics,
	InventoryView = InventoryView,
	InventoryViewContentBlueprints = InventoryViewContentBlueprints,
	ItemBlueprintGenerator = ItemBlueprintGenerator,
	Text = Text,
	lantern_recommendations_active = function()
		return type(Features.lantern_recommendations_active) == "function" and Features.lantern_recommendations_active()
	end,
	release_runtime_caches = function()
		if type(Layout.clear_runtime_caches) == "function" then
			Layout.clear_runtime_caches()
		end
		if type(Features.clear_runtime_caches) == "function" then
			Features.clear_runtime_caches()
		end
	end,
})

if type(Features.set_curio_acquisition_provider) == "function" then
	Features.set_curio_acquisition_provider(CurioAcquisition)
end

if type(CurioAcquisition.set_favorite_integration) == "function" then
	CurioAcquisition.set_favorite_integration(FavoriteIntegration)
end

-- HOTFIX146: expose the existing GodrollStore verdict to Auto Crafter.
-- It never independently classifies a mission/manual/automatic item as trash.
mod.verified_owned_spares146 = function(gear, profiles)
    if type(CurioAcquisition.verified_owned_spares146)~="function" then
        return nil, "protection_adapter_unavailable"
    end
    return CurioAcquisition.verified_owned_spares146(mod,gear,profiles)
end

-- Darktide Modpack: mission/penance rewards do not pass through vendor purchase
-- callbacks. GearService is the common authoritative cache event for newly
-- created gear, so queue the same cleanup-only GodRoll/Mastery lifecycle.
if GearService and GearService.on_gear_created and type(CurioAcquisition.schedule_cleanup_only) == "function" then
	mod:hook_safe(GearService, "on_gear_created", function(_, gear_id)
        mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
		CurioAcquisition.schedule_cleanup_only(mod, "gear-created:" .. tostring(gear_id or "unknown"))
	end)
end

-- Manual Hadron/Mk changes update an existing gear_id. Queue the same hub audit
-- after external updates while ignoring our own lifecycle mutations.
if GearService and GearService.on_gear_updated and type(CurioAcquisition.schedule_cleanup_only) == "function" then
	mod:hook_safe(GearService, "on_gear_updated", function(_, gear_id)
        mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
		if type(CurioAcquisition.godroll_lifecycle_inflight) == "function" and CurioAcquisition.godroll_lifecycle_inflight() then
			return
		end
		CurioAcquisition.schedule_cleanup_only(mod, "gear-updated:" .. tostring(gear_id or "unknown"))
	end)
end

if type(Features.set_diagnostics_provider) == "function" then
	Features.set_diagnostics_provider(Diagnostics)
end

if type(Layout.set_item_customization_provider) == "function" then
	Layout.set_item_customization_provider(ItemCustomization)
end

if type(Layout.set_custom_tier_provider) == "function" then
	Layout.set_custom_tier_provider(CustomTier)
end

if type(ItemCustomization.install) == "function" then
	ItemCustomization.install(mod, InventoryWeaponsView, Layout)
end

if type(Features.configure_search) == "function" then
	Features.configure_search(mod, {
		CompactCurioPerkSearchTerms = Layout.compact_curio_perk_search_terms,
		CompactWeaponPerkSearchTerms = Layout.compact_weapon_perk_search_terms,
		CurioTraitSearchTerms = Layout.curio_trait_search_terms,
		CustomTier = CustomTier,
		ItemCustomization = ItemCustomization,
		NormalizeGlobalStoreWidgets = function(view, item_grid)
			local armoury_global = type(CharacterOverviewUI.is_global_store_view) == "function"
				and CharacterOverviewUI.is_global_store_view(view)
			local melk_global = false

			if type(CharacterOverviewUI.melk_grid_route) == "function" then
				local _, global_store = CharacterOverviewUI.melk_grid_route(view)
				melk_global = global_store == true
			end

			if not armoury_global and not melk_global then
				return 0, 0
			end

			local global_store = FeatureDomains and FeatureDomains.global_store
			local normalize_widgets = global_store and global_store.normalize_widgets

			if type(normalize_widgets) ~= "function" then
				return 0, 0
			end

			local portrait_size = 34

			if type(Layout.global_store_character_photo_size) == "function" then
				portrait_size = Layout.global_store_character_photo_size(mod)
			end

			return normalize_widgets(item_grid, portrait_size)
		end,
	})
end
RuntimeLifecycle.configure({
	Features = Features,
	Layout = Layout,
	SearchUI = SearchUI,
	ViewElementGrid = ViewElementGrid,
	mod = mod,
})
if type(ItemCustomization.set_change_listener) == "function" then
	ItemCustomization.set_change_listener(function()
		if type(Layout.invalidate_item_customization_tracking) == "function" then
			Layout.invalidate_item_customization_tracking()
		end
		if type(Features.search_settings_changed) == "function" then
			Features.search_settings_changed("customization_changed")
		end
	end)
end

AccountMutationGuard.configure({
	mod = mod,
	auto_crafter = AutoCrafter,
	additional_busy = CurioAcquisition.consecration_busy,
    claim_ports63 = {
        acquire=Features.acquire_account_operation,release=Features.release_account_operation,
        owner=Features.discard_owner,owner_age77=Features.account_operation_age77,
        is_current=Features.account_operation_is_current,
        context=CurioAcquisition.claim_recovery_ready63,
        manual_ready99=function(offer)
            if not CurioAcquisition.yield_native_reads99(mod,'native_manual_store99') then return false,'protected_owner_or_read' end
            if AutoCrafter.is_busy() then
                local state=AutoCrafter.snapshot()
                if type(state)~='table' or state.operation_inflight or state.operation_quarantined
                    or (tonumber(state.auxiliary_inflight_count) or 0)>0 then return false,'crafter_operation' end
                AutoCrafter.interrupt_for_external_mutation('native_manual_store99')
            end
            if AutoCrafter.is_busy() or Features.discard_owner()~=nil then return false,'unretired_owner' end
            return CurioAcquisition.manual_live_ready115()
        end,
        manual_settled108=function() CurioAcquisition.manual_settled108(mod) end,
        yield_optional108=function() return CurioAcquisition.yield_native_reads99(mod,'native_manual_action108') end,
        native_ready65=function()
            -- Native report/view settlement does not depend on shop availability,
            -- the HUB, or unrelated read-only scans. The existing arbiter and
            -- actual native write fences remain authoritative.
            CurioAcquisition.yield_native_reads99(mod,'native_report_ready88')
            local conflict,reason=CurioAcquisition.claim_write_conflict68(true)
            if conflict then return false,reason end
            if AutoCrafter.is_busy() then
                local state=AutoCrafter.snapshot()
                if type(state)~="table" or state.operation_inflight or state.operation_quarantined
                    or (tonumber(state.auxiliary_inflight_count) or 0)>0 then return false,"AUTOCRAFTER_WRITE_OR_QUARANTINE" end
                if type(AutoCrafter.interrupt_for_external_mutation)=="function" then
                    AutoCrafter.interrupt_for_external_mutation("mastery.native_report_claim65")
                end
            end
            if Features.discard_owner()~=nil then return false,"ACCOUNT_OPERATION_OWNER" end
            if AutoCrafter.is_busy() then return false,"AUTOCRAFTER_READ_OR_UI_OWNER" end
            conflict,reason=CurioAcquisition.claim_write_conflict68(true)
            return not conflict,reason
        end,
        native_receipt_ready84=function(pattern)
            local conflict,reason=CurioAcquisition.claim_write_conflict68(true,true,pattern)
            return not conflict,reason
        end,
        earned_context86=function()
            return mod:get('automatic_earned_mastery99')~=false and CurioAcquisition.earned_context86()
        end,
        earned_continue87=function()
            return not mod.native_claim_priority76() and mod:get('automatic_earned_mastery99')~=false
        end,
        earned_dependency101=function()
            return not CurioAcquisition.claim_dependency101(true)
        end,
        earned_receipt_ready123=function(pattern)
            -- Read-only preflight: do not confuse an optional owner with a
            -- durable dependency. The existing final port still rechecks
            -- actual active owners, receipt and current native authority.
            local conflict,reason=CurioAcquisition.claim_dependency101(true,true,pattern)
            return not conflict,reason
        end,
        earned_discover86=function()
            return mod:get('automatic_earned_mastery99')~=false and CurioAcquisition.earned_context86()
                and not mod.native_claim_priority76() and not mod.penance_window_requested67()
                and CurioAcquisition.memory57 and CurioAcquisition.memory57.admit(mod)
        end,
        earned_ready86=function()
            if not CurioAcquisition.earned_context86() or mod.native_claim_priority76()
                or AccountMutationGuard.has_pending() or AccountMutationGuard.wallet_pending66() then return false end
            -- Establish journal independence before interrupting optional
            -- owners. Actual owners are checked separately after the yield.
            if CurioAcquisition.claim_dependency101(true,true) then return false end
            if AutoCrafter.is_busy() then
                local state=AutoCrafter.snapshot()
                if type(state)~='table' or state.operation_inflight or state.operation_quarantined
                    or (tonumber(state.auxiliary_inflight_count) or 0)>0 then return false end
                AutoCrafter.interrupt_for_external_mutation('earned_track_ready100')
            end
            if AutoCrafter.is_busy() or not CurioAcquisition.yield_native_reads99(mod,'earned_track_ready88') then return false end
            return Features.discard_owner()==nil and not CurioAcquisition.claim_write_conflict68(true)
        end,
        ready=function()
            return CurioAcquisition.claim_recovery_ready63() and not AutoCrafter.is_busy()
                and Features.discard_owner()==nil
        end,
    },
})

-- Native report claims take priority over new optional account leases.
-- This is admission only, not a bypass of existing dispatched operations.
mod.manual_store_priority108=function()
    return AccountMutationGuard.manual_start108==true or Features.discard_owner()=='native_store_manual99'
end
mod.native_claim_priority76=function()
    if AccountMutationGuard.manual_start108 then return true end
    if type(AccountMutationGuard.native_waiting76)~="function" or AccountMutationGuard.native_waiting76() then return true end
    local progression=Managers and Managers.progression
    return progression and type(progression.is_fetching_session_report)=="function"
        and progression:is_fetching_session_report()==true or false
end

-- Read-only bridge for PenanceAdvisor's existing mutation owner. The
-- arbiter and unresolved inventory transactions remain authoritative.
mod._bi_penance_epoch67={}
mod.penance_lease_current67=function(lease)
    return type(lease)=="table" and lease.epoch==mod._bi_penance_epoch67
        and Features.account_operation_is_current("penance_managed67",lease.token)
end
mod.penance_write_conflict66=function(lease)
    local owner=Features.discard_owner()
    if lease~=nil and not mod.penance_lease_current67(lease) then return true end
    if CurioAcquisition.sync_write_blocker64(mod) then return true end
    return mod.penance_read_conflict66(true) or (owner~=nil and not mod.penance_lease_current67(lease))
        or CurioAcquisition.account_mutation_inflight()
end
-- Give an actually prepared managed proposal the next free scheduler turn.
-- No token is taken during talent planning, and no existing write is cancelled.
-- External preset builder asks before it even reads inventory. Only
-- planning can ignore receipt count. The proposal window, write conflict
-- and account lease still require a completely qualified managed write.
mod.penance_receipt_hold84=function()
    return CurioAcquisition.sync_write_blocker64(mod,true)
end
mod.penance_request_window67=function()
    if CurioAcquisition.sync_write_blocker64(mod) then
        mod._bi_penance_window_until67=nil;return false
    end
    if not mod.hub_work_ready74() or mod.native_claim_priority76() or mod.penance_read_conflict66(true) then return false end
    CurioAcquisition.yield_owned_read86(mod,'managed_proposal_ready88')
    if Features.discard_owner()~=nil or CurioAcquisition.account_mutation_inflight() then return false end
    if Application and type(Application.time_since_launch)=="function" then
        mod._bi_penance_window_until67=Application.time_since_launch()+2
        return true
    end
    return false
end
mod.penance_withdraw_window87=function()
    mod._bi_penance_window_until67=nil
end
mod.penance_window_requested67=function()
    if Features.discard_owner()=="penance_managed67" then return true end
    return Application and type(Application.time_since_launch)=="function"
        and (mod._bi_penance_window_until67 or 0)>Application.time_since_launch() or false
end
mod.penance_acquire67=function()
    if CurioAcquisition.sync_write_blocker64(mod) or not mod.hub_work_ready74() or mod.native_claim_priority76() then return nil end
    CurioAcquisition.yield_owned_read86(mod,'managed_acquire88')
    if mod.penance_read_conflict66(true) or Features.discard_owner()~=nil or CurioAcquisition.account_mutation_inflight() then return nil end
    if type(CurioAcquisition.defer_for_account_operation)=="function" then
        local ok,allowed=pcall(CurioAcquisition.defer_for_account_operation,mod,true)
        if not ok or allowed~=true then return nil end
    else return nil end
    local lease=Features.acquire_account_operation("penance_managed67",nil)
    if lease then mod._bi_penance_window_until67=nil end
    return lease and {token=lease,epoch=mod._bi_penance_epoch67} or nil
end
mod.penance_release67=function(lease)
    return mod.penance_lease_current67(lease) and Features.release_account_operation("penance_managed67",lease.token) or false
end
mod.penance_observe_write67=function(lease,promise)
    if not mod.penance_lease_current67(lease) then return false end
    return AccountMutationGuard.observe_penance_write67(promise)
end

if type(CurioAcquisition.set_consecration_dependencies) == "function" then
	CurioAcquisition.set_consecration_dependencies(mod, AccountMutationGuard, Features.acquire_account_operation, Features.release_account_operation, Features.account_operation_is_current)
end

AutoCrafter.configure({
	mod = mod,
	mutation_guard = AccountMutationGuard,
	account_operation = {
		acquire = function(owner, view)
			return type(Features.acquire_account_operation) == "function" and Features.acquire_account_operation(owner, view) or nil
		end,
		conflict = function(view)
			if AccountMutationGuard.has_pending and AccountMutationGuard.has_pending() then
				return "a previous native account request is still settling"
			end
            local unscoped109=CurioAcquisition.sync_write_blocker64(mod)
            if unscoped109 then return 'crafting wallet and participants not isolated: '..unscoped109 end
			-- Only already-dispatched mutations are hard conflicts. Read-only scans,
			-- scheduled passes, and unanswered discard prompts are safely deferred so
			-- stale automation state cannot permanently lock Auto Crafter.
			if type(CurioAcquisition.account_mutation_inflight) == "function" and CurioAcquisition.account_mutation_inflight() then
				return "automatic Curio acquisition has a purchase request in flight"
			elseif type(CurioAcquisition.account_mutation_inflight) ~= "function" and type(CurioAcquisition.is_busy) == "function" and CurioAcquisition.is_busy() then
				return "automatic Curio acquisition is already running"
			end

            -- HOTFIX124: do not let weapon Auto Crafter preempt Curio scans,
            -- purchases or Curio-first maintenance. No indefinite lock for a
            -- funds-wait / rotation-wait state (handled by priority_pending).
            if type(CurioAcquisition.priority_pending) == "function"
                and CurioAcquisition.priority_pending(mod) then
                return "Curio acquisition and maintenance have priority before weapon crafting"
            end
			if type(CurioAcquisition.defer_for_account_operation) == "function" then
				local ok, deferred, reason = pcall(CurioAcquisition.defer_for_account_operation, mod)

				if not ok or deferred == false then
					return ok and tostring(reason or "automatic Curio acquisition could not be deferred") or "automatic Curio acquisition deferral failed"
				end
			end

			if type(Features.defer_morningstar_auto_discard_for_account_operation) == "function" then
				local ok, deferred, reason = pcall(Features.defer_morningstar_auto_discard_for_account_operation, mod)

				if not ok or deferred == false then
					return ok and tostring(reason or "automatic inventory discard could not be deferred") or "automatic inventory discard deferral failed"
				end
			elseif type(Features.morningstar_auto_discard_has_started) == "function" and Features.morningstar_auto_discard_has_started() then
				return "automatic inventory discard is already running"
			end

			-- Quick Level Mastery and native vendor purchases expose their active
			-- request through this field. Never start over that wallet mutation.
			if auto_crafter_read(view, "_purchase_promise") ~= nil then
				return "another Brunt purchase is already in flight"
			end

			return nil
		end,
		is_current = function(owner, token)
			return type(Features.account_operation_is_current) ~= "function" or Features.account_operation_is_current(owner, token)
		end,
		release = function(owner, token)
			return type(Features.release_account_operation) ~= "function" or Features.release_account_operation(owner, token)
		end,
	},
	get_selected_offer = function(view)
		return view and view._previewed_offer
	end,
	get_selected_offer_snapshot = auto_crafter_selected_offer_snapshot,
	on_item_favorited = function(gear_id)
		return FavoriteIntegration.apply_auto_crafter_color(mod, gear_id)
	end,
	is_myfavorites_available = FavoriteIntegration.is_myfavorites_available,
	myfavorites_color_preview = function(index)
		return FavoriteIntegration.color_preview(mod, index)
	end,
	select_offer = auto_crafter_select_offer,
	ViewElementGrid = ViewElementGrid,
})
AccountMutationGuard.install_hooks(mod)


local Runtime = no_op_module(mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_runtime"), "BetterInventory_runtime.lua", {
	configure = function()
		return nil
	end,
	install = function()
		return nil
	end,
})

Runtime.configure({
	mod = mod,
	Layout = Layout,
	Features = Features,
	CurioAcquisition = CurioAcquisition,
	ItemCustomization = ItemCustomization,
	EquipmentPersistence = EquipmentPersistence,
	SettingsRegistry = SettingsRegistry,
	Diagnostics = Diagnostics,
	AutoCrafter = AutoCrafter,
	Capabilities = Capabilities,
	CharacterOverviewUI = CharacterOverviewUI,
	FeatureDomains = FeatureDomains,
	FavoriteIntegration = FavoriteIntegration,
	GodStatCheckerIntegration = GodStatCheckerIntegration,
	CraftingMechanicusModifyView = CraftingMechanicusModifyView,
	CreditsVendorView = CreditsVendorView,
	MainMenuView = MainMenuView,
	InventoryBackgroundView = InventoryBackgroundView,
	ItemGridViewBase = ItemGridViewBase,
	ItemGridViewBaseDefinitions = ItemGridViewBaseDefinitions,
	InventoryWeaponsView = InventoryWeaponsView,
	ViewElementGrid = ViewElementGrid,
	VendorInteractionViewBase = VendorInteractionViewBase,
	WeaponOptionsPanel = WeaponOptionsPanel,
	SearchUI = SearchUI,
	RuntimeLifecycle = RuntimeLifecycle,
    AccountMutationGuard = AccountMutationGuard,
})
if type(ProfileSpawnerCompatibility.install) == "function" then
	ProfileSpawnerCompatibility.install(mod, UIProfileSpawner)
end
Runtime.install()

-- HOTFIX109: presentation-only refresh of the operative-selection wallet.
-- Isolated from all purchase/crafting/Curio/GodRoll controllers.
local wallet109_ok, WalletDisplayRefresh = pcall(mod.io_dofile, mod,
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_wallet_display_refresh")
if wallet109_ok and type(WalletDisplayRefresh) == "table" and type(WalletDisplayRefresh.install) == "function" then
    local ok, installed = pcall(WalletDisplayRefresh.install, mod, {
        MainMenuView = MainMenuView,
        AccountMutationGuard = AccountMutationGuard,
        CurioAcquisition = CurioAcquisition,
        AutoCrafter = AutoCrafter,
    })
    if not ok or installed ~= true then
        mod:warning("[Wallet109] Display-only wallet refresh unavailable; existing native behavior preserved.")
    end
else
    mod:warning("[Wallet109] Display-only wallet refresh module missing; existing native behavior preserved.")
end

-- HOTFIX111: Observe native CraftingService promises without changing them.
-- This cannot issue crafting/purchase requests or modify Curios/GodRoll rules.
local crafting111_ok, CraftingAudit111 = pcall(mod.io_dofile, mod,
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_crafting_audit111")
if crafting111_ok and type(CraftingAudit111) == "table" and type(CraftingAudit111.install) == "function" then
    local ok, installed = pcall(CraftingAudit111.install, mod)
    if not ok or installed ~= true then
        mod:warning("[CraftAudit111] Read-only craft audit unavailable; original transactions unchanged.")
    end
else
    mod:warning("[CraftAudit111] Audit file missing; original transactions unchanged.")
end

SearchHooks.install({
	mod = mod,
	Features = Features,
	SearchUI = SearchUI,
	RuntimeLifecycle = RuntimeLifecycle,
	ItemGridViewBase = ItemGridViewBase,
	InventoryWeaponsView = InventoryWeaponsView,
	CraftingMechanicusModifyView = CraftingMechanicusModifyView,
	MarksVendorView = MarksVendorView,
	VendorViewBase = VendorViewBase,
	ViewElementGrid = ViewElementGrid,
	release_item_grid_view_runtime = Runtime.release_item_grid_view_runtime,
})

local function extend_runtime_callback(callback_name, extension)
	local runtime_callback = mod[callback_name]

	mod[callback_name] = function(...)
		if type(runtime_callback) == "function" then
			if callback_name == "on_unload" or callback_name == "on_disabled" then
				local ok, err = pcall(runtime_callback, ...)
				if not ok then
					pcall(mod.error, mod, "%s", "Cleanup callback failed: " .. tostring(err))
				end
			else
				runtime_callback(...)
			end
		end

		return extension(...)
	end
end

extend_runtime_callback("on_enabled", function()
	if AccountMutationGuard.set_active then AccountMutationGuard.set_active(true) end
	return CustomTier.refresh(mod)
end)
extend_runtime_callback("on_enabled", function()
	return GodStatCheckerIntegration.on_enabled(mod, CustomTier)
end)
extend_runtime_callback("on_all_mods_loaded", function()
	return CustomTier.install(mod)
end)
extend_runtime_callback("on_all_mods_loaded", function()
	return GodStatCheckerIntegration.install(mod, CustomTier)
end)
extend_runtime_callback("on_setting_changed", function(setting_id)
	return CustomTier.on_setting_changed(mod, setting_id)
end)
extend_runtime_callback("on_setting_changed", function(setting_id)
	return GodStatCheckerIntegration.on_setting_changed(mod, setting_id)
end)
extend_runtime_callback("on_settings_reset", function()
	return CustomTier.refresh(mod)
end)
extend_runtime_callback("on_settings_reset", function()
	return GodStatCheckerIntegration.on_settings_reset(mod)
end)
extend_runtime_callback("on_disabled", function()
    if mod.background_cancel75 then mod.background_cancel75() end
	if AccountMutationGuard.set_active then AccountMutationGuard.set_active(false) end
	return CustomTier.on_disabled()
end)
extend_runtime_callback("on_disabled", function()
	return GodStatCheckerIntegration.on_disabled()
end)
extend_runtime_callback("on_unload", function()
    if mod.background_cancel75 then mod.background_cancel75() end
	if AccountMutationGuard.set_active then AccountMutationGuard.set_active(false) end
	return CustomTier.on_disabled()
end)
extend_runtime_callback("on_unload", function()
    if crafting111_ok and type(CraftingAudit111) == "table" and type(CraftingAudit111.summary) == "function" then
        local ok, report = pcall(CraftingAudit111.summary)
        if ok then mod:info("[CraftAudit111] SESSION %s", tostring(report)) end
    end
end)
extend_runtime_callback("on_unload", function()
	return GodStatCheckerIntegration.on_disabled()
end)
extend_runtime_callback("on_unload", function()

	if rawget(_G, "AutoCrafterHelperHudState") == auto_crafter_hud_bridge then
		rawset(_G, "AutoCrafterHelperHudState", nil)
	end
end)

-- HOTFIX28: async read-only inventory audit, no purchases/crafting/settings writes.
mod:command("curio_upgrade_status", "Read-only owned Curio candidates, upgrade and queue audit", function()
	local ok, promise=pcall(CurioAcquisition.curio_status28,mod)
	if not ok or not promise or type(promise.next)~='function' then
		mod:warning('CURIO29 AUDIT unavailable: %s',tostring(promise))
		return
	end
	mod:echo('CURIO29: reading owned Curios (READ ONLY); complete result in console log')
	promise:next(function(text)
		mod:info('%s',tostring(text))
		mod:echo('CURIO29 audit complete; inspect console log for per-item reasons')
	end):catch(function(error_value)
		mod:warning('CURIO29 read-only audit failed: %s',tostring(error_value))
	end)
end)

-- HOTFIX28: non-mutating full exact-Mk audit of old and new melee/ranged copies.
mod:command('weapon_mk_status','Read-only weapon Mk duplicate and replacement audit',function()
	local ok,promise=pcall(CurioAcquisition.weapon_mk_status28,mod)
	if not ok or not promise or type(promise.next)~='function' then
		mod:warning('WEAPON29 audit unavailable: %s',tostring(promise))
		return
	end
	mod:echo('WEAPON29 reading all owned weapons of the current operative (READ ONLY)')
	promise:next(function(report)
		mod:info('%s',tostring(report))
		mod:echo('WEAPON29 audit complete; see game console log')
	end):catch(function(e)mod:warning('WEAPON29 audit failed: %s',tostring(e))end)
end)


mod:command("gear_migration_status","Read only: check verified replacements and reference topology",function()
    CurioAcquisition.gear_audit32(mod):next(function(report)
        mod:echo("MIGRATION32 %s. See console for each gear ID.",tostring(report.reason))
        for _,row in ipairs(report.rows or {}) do
            local plan=row.plan
            local refs={}
            for _,ref in ipairs(plan and plan.presets or {}) do
                refs[#refs+1]=tostring(ref.id).."/"..tostring(ref.slot)
            end
            mod:info("GEAR32 id=%s owner=%s kind=%s type_or_mk=%s power=%s rarity=%s godroll=%s replacement=%s active=%s presets=%s favorite=%s reservation=%s action=%s reason=%s",
                row.id,row.owner,tostring(row.kind),tostring(row.primary or row.mk),tostring(row.power),tostring(row.rarity),tostring(row.godroll),
                tostring(plan and plan.new),tostring(plan and plan.active),table.concat(refs,","),tostring(plan and plan.favorite),
                tostring(plan and plan.reservation),row.action,row.reason)
        end
    end):catch(function(reason) mod:warning("MIGRATION32 readback unavailable: %s",tostring(reason)) end)
end)

-- NEXT42: read-only recovery evidence; deliberately no automatic empty journal.
mod:command("bi42_journal_status", "Inspect purchase journal admission (read only)", function()
    local safety=mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
    local _,known,reason=safety.journal_status42(mod)
    local _,plan_known,plan_reason=safety.prospective_plans41(mod)
    mod:echo("BI42 journal=%s (%s); projection=%s (%s)", tostring(known),tostring(reason),tostring(plan_known),tostring(plan_reason))
    if known~=true then mod:echo("No automatic initialization. A verified current-account/save journal or independently confirmed first-use evidence is required.") end
end)
