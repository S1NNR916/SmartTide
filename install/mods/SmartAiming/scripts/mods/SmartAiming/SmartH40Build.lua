-- Read-only build snapshot: cached equipment, live talent flags and stat buffs.
-- Source: player_unit_weapon_extension._wielded_weapon / Weapon.buffs,
-- player_unit_talent_extension.has_special_rule / buff_extension.stat_buffs.
local M={}
local function has(list,name)
    if type(list)~='table' then return false end
    for i=1,#list do
        if list[i]==name then return true end
    end
    return false
end
local function finite(value)
    return type(value)=='number' and value==value and value<math.huge and value>-math.huge
end
local function get_wielded(ext)
    if not ext or type(ext._wielded_weapon)~='function' then return nil end
    local ok,w=pcall(ext._wielded_weapon,ext,ext._inventory_component,ext._weapons)
    return ok and type(w)=='table' and w or nil
end
local function has_buff(buff,name)
    if not buff or type(buff.has_buff_using_buff_template)~='function' then return false end
    local ok,value=pcall(buff.has_buff_using_buff_template,buff,name)
    return ok and value==true
end
local function talent_flag(ext,name)
    if not ext or type(ext.has_special_rule)~='function' then return false end
    local ok,value=pcall(ext.has_special_rule,ext,name)
    return ok and value==true
end
function M.new()
    local self={unit=nil,weapon=nil,next_at=0,static={},value={}}
    local function refresh_equipment(w)
        local item=w and w.item
        local buffs=w and w.buffs
        local equipped=buffs and buffs.on_equip
        local function trait(suffix)
            if not w or not w.weapon_template then return false end
            local weapon_name=w.weapon_template.name
            local family=type(weapon_name)=='string' and weapon_name:match('^(forcestaff_p%d)')
            local prefix=family and ('weapon_trait_bespoke_'..family..'_') or
                'weapon_trait_bespoke_plasmagun_p1_'
            return has(equipped,prefix..suffix)
        end
        self.static={
            -- Names below are exactly from weapon_traits_bespoke_*.lua 1.13.4.
            peril_crit=trait('warp_charge_critical_strike_chance_bonus'),
            weakspot_quell=trait('vents_warpcharge_on_weakspot_hits'),
            chain_charge=trait('faster_charge_on_chained_secondary_attacks'),
            crit_double=trait('double_shot_on_crit'),
            inferno_chain_power=trait('power_bonus_on_continuous_fire'),
            inferno_rending=trait('burned_targets_receive_rending_debuff'),
            voidblast_burn=trait('warp_burninating_on_crits'),
            voidblast_rending=trait('rend_armor_on_aoe_charge'),
            electro_jumps=trait('increased_max_jumps'),
            plasma_heat_crit=trait('crit_chance_scaled_on_heat'),
            plasma_heat_power=trait('power_bonus_scaled_on_heat'),
            plasma_chain_power=trait('power_bonus_on_continuous_fire'),
            plasma_chain_cool=trait('reduced_overheat_on_continuous_fire'),
            plasma_low_heat_charge=trait('lower_overheat_gives_faster_charge'),
            plasma_charge_crit=trait('charge_level_increases_critical_strike_chance'),
            plasma_crit_cool=trait('reduced_overheat_on_critical_strike'),
            -- Perks/base stats are already compiled by Weapon:_init_traits.
            -- Do not add their multipliers a second time.
            native_perk_count=item and type(item.perks)=='table' and #item.perks or 0,
        }
    end
    function self:read(unit,ext,t,live)
        if not unit then return {} end
        t=finite(t) and t or 0
        local w=get_wielded(ext)
        if w~=self.weapon or unit~=self.unit then
            self.unit=unit;self.weapon=w;self.next_at=0
            refresh_equipment(w)
        end
        -- Preserve the historical cached API for noncombat consumers. Staff
        -- decisions explicitly request read_live; native stat_buffs has no
        -- revision token that would make a half-second combat cache safe.
        if not live and t<self.next_at and t>=self.next_at-0.50 then return self.value end
        -- Equipment traits are stable between wield changes; refresh their
        -- bounded list periodically. Combat modifiers are sampled on EVERY
        -- decision, including same-time buff mutation and clock rollback.
        if t>=self.next_at or t<self.next_at-0.50 then
            refresh_equipment(w)
            self.next_at=t+0.50
        end
        local p={}
        for key,value in pairs(self.static) do p[key]=value end
        local skill=ScriptUnit and ScriptUnit.has_extension
            and ScriptUnit.has_extension(unit,'talent_system')
        p.shriek_vent=talent_flag(skill,'shout_warp_charge_vent_improved')
        p.shriek_peril_damage=talent_flag(skill,'psyker_discharge_damage_per_warp_charge')
        p.spread_soulblaze=talent_flag(skill,'psyker_spread_warpfire_on_kill')
        p.infinite_casting=talent_flag(skill,'psyker_overcharge_stance_infinite_casting')
        local buff=ScriptUnit and ScriptUnit.has_extension
            and ScriptUnit.has_extension(unit,'buff_system')
        if buff and type(buff.stat_buffs)=='function' then
            local ok,stats=pcall(buff.stat_buffs,buff)
            if ok and type(stats)=='table' then
                -- Native additive modifiers reflect passive talents, perks,
                -- blessing stacks and momentary combat buffs; never invent a tier.
                p.ranged_damage=finite(stats.ranged_damage) and stats.ranged_damage or 0
                p.critical_chance=finite(stats.critical_strike_chance)
                    and stats.critical_strike_chance or 0
                p.ranged_power=finite(stats.ranged_power_level_modifier)
                    and stats.ranged_power_level_modifier or 0
            end
        end
        -- R12 (Havoc 40 guide, native psyker_buff_templates / force sword
        -- traits): live passive buffs whose value rises with Peril. Warp
        -- Rider lerps damage by warp charge, Unstable Power (on_equip, kept
        -- while carried) lerps force sword power, One with the Warp lerps
        -- toughness damage taken; Kinetic Deflection works below 0.97 Peril.
        p.peril_damage=has_buff(buff,'psyker_warp_charge_increase_force_weapon_damage')
            or has_buff(buff,'weapon_trait_bespoke_forcesword_2h_p1_warp_charge_power_bonus')
            or has_buff(buff,'weapon_trait_bespoke_forcesword_p1_warp_charge_power_bonus')
        p.peril_toughness=has_buff(buff,'psyker_warp_charge_reduces_toughness_damage_taken')
        p.block_peril=has_buff(buff,'psyker_block_costs_warp_charge')
        self.value=p
        return p
    end
    function self:read_live(unit,ext,t)
        return self:read(unit,ext,t,true)
    end
    return self
end
return M
