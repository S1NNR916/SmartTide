-- Native context is read once per short cache window, not once per feature.
-- Unknown native fields stay unknown; never infer "safe" from nil.
local M={}
-- Constant private catalogs, shared across provider instances; never mutated.
local protection_keywords={"resist_death","unkillable","invulnerable","damage_immune","stun_immune","uninterruptible"}
local protection_stats={"damage_taken_multiplier","damage_taken_modifier","melee_damage_taken_multiplier","melee_damage_taken_modifier","ranged_damage_taken_multiplier","toughness_damage_taken_multiplier"}
local function current_time()
    local manager=Managers and Managers.time
    if manager and type(manager.time)=='function' then
        local ok,t=pcall(manager.time,manager,'main')
        if ok and type(t)=='number' and t==t and t<math.huge and t>-math.huge then return t end
    end
    return nil
end
function M.new(core,clock)
    clock=clock or current_time
    local cached,at,epoch=nil,-100,1
    local api={}
    local rows=setmetatable({},{__mode='k'})
    local frame_t,frame_scene=nil,nil
    local positions=setmetatable({},{__mode="k"})
    local ammunition=setmetatable({},{__mode="k"})
    local ability_reads=setmetatable({},{__mode="k"})
    local Ammo52
    local distance_reads=0
    local cached_player,identity_player,identity_unit=nil,nil,nil
    local local_player_cache
    local profiles=setmetatable({},{__mode='k'})
    local identity_seen=false
    local last_begin_t,last_begin_scene=nil,nil
    local counts={hits=0,reads=0,invalidations=0,unknown=0,frames=0}
    local allowed={
        health_system={current_health=true,max_health=true,current_health_percent=true,
            permanent_damage_taken=true,num_wounds=true,max_wounds=true},
        toughness_system={current_toughness_percent=true},
        unit_data_system={breed=true},
    }
    local function finite(t) return type(t)=='number' and t==t and t<math.huge and t>-math.huge end
    local function clear()
        for k in pairs(rows) do rows[k]=nil end
        for k in pairs(positions) do positions[k]=nil end
        for k in pairs(ammunition) do ammunition[k]=nil end
        for k in pairs(ability_reads) do ability_reads[k]=nil end
        for k in pairs(profiles) do profiles[k]=nil end
        local_player_cache=nil
        counts.frames=counts.frames+1;cached=nil;cached_player=nil
    end
    local function sync_frame()
        local t=clock()
        local scene=Managers and Managers.state and Managers.state.mission
        if not finite(t) or t~=frame_t or scene~=frame_scene then
            if frame_scene~=nil and scene~=frame_scene or finite(t) and finite(frame_t) and t<frame_t then
                epoch=epoch+1;identity_seen=false
            end
            clear();frame_t=t;frame_scene=scene
        end
        return t
    end
    function api:begin_frame(share_existing)
        local t=sync_frame()
        if not share_existing or not finite(t) or (last_begin_t==t and last_begin_scene==frame_scene) then clear() end
        last_begin_t,last_begin_scene=t,frame_scene
    end
    function api:invalidate_unit(unit)
        if unit then
            if rows[unit] or positions[unit] then counts.invalidations=counts.invalidations+1 end
            rows[unit]=nil;positions[unit]=nil;ammunition[unit]=nil;ability_reads[unit]=nil
        end
    end
    local function extension(unit,system)
        if not unit or not ScriptUnit or type(ScriptUnit.has_extension)~='function' then return nil end
        local ok,value=pcall(ScriptUnit.has_extension,unit,system)
        if ok then return value end
    end
    local function native_group(unit,system,ext,t)
        if not finite(t) then return nil end
        local row=rows[unit]
        if not row then row={};rows[unit]=row end
        local group=row[system]
        if not group or group.ext~=ext then
            group={ext=ext}
            row[system]=group
        end
        return group
    end
    local function native_extension(unit,system,resolved)
        if not unit then return nil end
        if system=='health_system' and HEALTH_ALIVE and HEALTH_ALIVE[unit]==false then
            api:invalidate_unit(unit)
            return nil
        end
        -- Revalidate even within the same frame (e.g. extension replacement).
        local ext=resolved or extension(unit,system)
        if ext then return ext end
        local row=rows[unit]
        if row then row[system]=nil end
        counts.unknown=counts.unknown+1
    end
    local function native_value(ext,group,method,fresh)
        local reader=ext[method]
        if type(reader)~='function' then
            if group then group[method]=nil end
            counts.unknown=counts.unknown+1
            return nil,ext
        end
        if not fresh and group and group[method]~=nil then
            counts.hits=counts.hits+1;return group[method],ext,'NATIVE_FRAME_FORECAST'
        end
        counts.reads=counts.reads+1
        local valid,value=pcall(reader,ext)
        if not valid or (method=='breed' and type(value)~='table')
            or (method~='breed' and (not finite(value) or value<0
                or (method=='current_health_percent' and value>1))) then
            if group then group[method]=nil end
            counts.unknown=counts.unknown+1;return nil,ext
        end
        if group then group[method]=value end
        return value,ext,fresh and 'NATIVE_READBACK' or 'NATIVE_READ'
    end
    local function native_read(unit,system,method,t,fresh)
        local ext=native_extension(unit,system)
        if not ext then return nil end
        return native_value(ext,native_group(unit,system,ext,t),method,fresh)
    end
    function api:read_native(unit,system,method,fresh)
        if not unit or not allowed[system] or not allowed[system][method] then return nil end
        return native_read(unit,system,method,sync_frame(),fresh)
    end
    function api:survival(unit)
        if not unit then return nil end
        local t=sync_frame()
        local health=native_read(unit,'health_system','current_health_percent',t)
        local toughness=native_read(unit,'toughness_system','current_toughness_percent',t)
        return health,toughness
    end
    -- Ability sensors resolve both extensions before checking native liveness.
    -- Use those witnesses for the forecast and keep the existing ratio fallback.
    function api:ability_vitals(unit,health_extension,toughness_extension)
        if not unit or not health_extension then return nil end
        local t=sync_frame()
        local ext=native_extension(unit,'health_system',health_extension)
        if not ext then return nil end
        local group=native_group(unit,'health_system',ext,t)
        local hp=native_value(ext,group,'current_health')
        local percent=native_value(ext,group,'current_health_percent')
        local maximum
        if percent==nil then maximum=native_value(ext,group,'max_health') end
        local toughness
        if toughness_extension then
            toughness=native_value(toughness_extension,native_group(unit,'toughness_system',toughness_extension,t),
                'current_toughness_percent')
        end
        return hp,percent,maximum,toughness
    end
    -- Shared native values with one extension identity check for the whole
    -- observation. Return scalars so callers cannot change the cached group.
    function api:health(unit,include_wounds,fresh,include_permanent)
        if not unit then return nil end
        local t=sync_frame()
        local ext=native_extension(unit,'health_system')
        if not ext then return nil end
        local group=native_group(unit,'health_system',ext,t)
        local hp=native_value(ext,group,'current_health',fresh)
        local maximum=native_value(ext,group,'max_health',fresh)
        local permanent
        if include_permanent~=false then permanent=native_value(ext,group,'permanent_damage_taken',fresh) end
        if include_wounds then
            local wounds=native_value(ext,group,'num_wounds',fresh)
            local max_wounds=native_value(ext,group,'max_wounds',fresh)
            local toughness=native_read(unit,'toughness_system','current_toughness_percent',t,fresh)
            return hp,maximum,permanent,wounds,max_wounds,toughness
        end
        return hp,maximum,permanent
    end
    local function read_warp(ext)
        local component=ext:read_component('warp_charge')
        if component then return component.current_percentage,component.state end
    end
    -- The warp component is a live engine proxy. Only retain its two scalars.
    function api:peril(unit,data)
        local t=sync_frame()
        local ext=data or native_extension(unit,'unit_data_system')
        if not unit or not ext or type(ext.read_component)~='function' then return nil end
        local group=native_group(unit,'unit_data_system',ext,t)
        if group and group.peril~=nil then
            counts.peril_hits=(counts.peril_hits or 0)+1
            return group.peril,group.peril_state,'NATIVE_FRAME_FORECAST'
        end
        counts.peril_reads=(counts.peril_reads or 0)+1
        local ok,percent,state=pcall(read_warp,ext)
        if not ok or not finite(percent) or percent<0 then return nil end
        if type(state)~='string' then state=nil end
        if group then group.peril=percent;group.peril_state=state end
        return percent,state,'NATIVE_READ'
    end
    -- Single ammo computation for Support decisions and AutoLoot informational scans.
    -- Native readback uses fresh=true. A failed/absent field is UNKNOWN, never zero.
    -- Scalar-only record; callers must not modify it or keep it across a frame.
    local function count52(key) counts[key]=(counts[key] or 0)+1 end
    local function valid_nonnegative52(n) return finite(n) and n>=0 end
    -- PositionLookupManager stores registration states 1/2, not boolean true.
    -- Each slot is an independent native observation. A bad primary proxy must
    -- not prevent a valid secondary observation. No resource is inferred from nil.
    local function ammo_slot52(ude,visual,unit,slot)
        local comp=ude:read_component(slot)
        local template=type(visual.weapon_template_from_slot)=='function'
            and visual:weapon_template_from_slot(slot) or nil
        local hud=type(template)=='table' and template.hud_configuration
        if type(hud)=='table' and hud.uses_ammunition==false then
            return nil,'NOT_APPLICABLE'
        end
        if not comp then return nil,'UNKNOWN' end
        local mr=Ammo52.max_ammo_in_reserve(comp)
        if not valid_nonnegative52(mr) or mr==0 then return nil,'UNKNOWN' end
        local r=Ammo52.current_ammo_in_reserve(comp)
        local c=Ammo52.current_ammo_in_clips(comp)
        local mc=Ammo52.max_ammo_in_clips(comp)
        if not valid_nonnegative52(r) or not valid_nonnegative52(c) or not valid_nonnegative52(mc) then
            return nil,'UNKNOWN'
        end
        local total,max=r+c,mr+mc
        if not finite(total) or not finite(max) or total<r or total<c or max<mr or max<mc or max<=0 then
            return nil,'UNKNOWN'
        end
        local missing=math.max(0,math.min(1,1-total/max))
        return {id=unit,slot=slot,current=total,max=max,missing=missing,
            current_total=total,max_total=max,missing_ratio=missing,reserve_room=math.max(0,mr-r),
            reserve=r,max_reserve=mr,clip=c,max_clip=mc,quality='NATIVE',state='KNOWN'},'KNOWN'
    end
    local function ammo_read52(ude,visual,unit)
        if not Ammo52 then
            local ok,a=pcall(require,'scripts/utilities/ammo')
            if not ok or type(a)~='table' then return nil,'UNKNOWN' end
            Ammo52=a
        end
        local non_ammo=0
        for i=1,2 do
            local slot=i==1 and 'slot_primary' or 'slot_secondary'
            local ok,value,status=pcall(ammo_slot52,ude,visual,unit,slot)
            if ok and value then return value,'KNOWN' end
            if ok and status=='NOT_APPLICABLE' then non_ammo=non_ammo+1 end
        end
        return nil,non_ammo==2 and 'NOT_APPLICABLE' or 'UNKNOWN'
    end
    function api:ammo52(unit,fresh)
        local t=sync_frame()
        if not unit or (ALIVE and not ALIVE[unit]) or (HEALTH_ALIVE and not HEALTH_ALIVE[unit]) then
            if unit then ammunition[unit]=nil end;return nil,'UNKNOWN','UNKNOWN'
        end
        local ude=extension(unit,'unit_data_system')
        local visual=extension(unit,'visual_loadout_system')
        if not ude or not visual or type(ude.read_component)~='function' then
            ammunition[unit]=nil;return nil,'UNKNOWN','UNKNOWN'
        end
        local row=ammunition[unit]
        if not fresh and finite(t) and row and row.ude==ude and row.visual==visual then
            count52('ammo_hits52');return row.value,'NATIVE_FRAME_FORECAST','KNOWN'
        end
        count52('ammo_reads52')
        local v,status=ammo_read52(ude,visual,unit)
        if not v then
            ammunition[unit]=nil
            count52(status=='NOT_APPLICABLE' and 'ammo_not_applicable52' or 'ammo_unknown52')
            return nil,status,status
        end
        if finite(t) then ammunition[unit]={ude=ude,visual=visual,value=v} end
        return v,fresh and 'NATIVE_READBACK' or 'NATIVE_READ','KNOWN'
    end
    -- Parameterized resource observations; the pool is part of identity.
    -- Do not cache readiness or action admission. They remain direct at commit.
    local ability_methods52={remaining_ability_resource=true,get_ability_resource_cost_per_charge=true,
        remaining_ability_charges=true,max_ability_charges=true}
    local pools52={combat_ability=true,grenade_ability=true,pocketable_ability=true}
    function api:ability_resource52(unit,method,pool,fresh)
        if not ability_methods52[method] or not pools52[pool] then return nil end
        local t=sync_frame()
        if not unit or (ALIVE and not ALIVE[unit]) or (HEALTH_ALIVE and not HEALTH_ALIVE[unit]) then
            if unit then ability_reads[unit]=nil end
            return nil
        end
        local ext=extension(unit,'ability_system')
        if not ext or type(ext[method])~='function' then ability_reads[unit]=nil;return nil end
        local row=ability_reads[unit]
        if not row or row.ext~=ext then row={ext=ext};if finite(t) then ability_reads[unit]=row end end
        local values=row[pool]
        if not fresh and finite(t) and values and values[method]~=nil then
            count52('ability_hits52');return values[method],'NATIVE_FRAME_FORECAST'
        end
        count52('ability_reads52')
        local ok,v=pcall(ext[method],ext,pool)
        if not ok or not valid_nonnegative52(v) then if values then values[method]=nil end;return nil end
        if finite(t) then if not values then values={};row[pool]=values end;values[method]=v end
        return v,'NATIVE_READ'
    end
    function api:invalidate_resources52(unit)
        if unit then ammunition[unit]=nil;ability_reads[unit]=nil end
    end
    -- Cache only scalar coordinates: engine vectors are temporary objects.
    -- This is forecast geometry, never a commit-time collision/LOS witness.
    local function position(unit,t)
        if not unit or not Unit or type(Unit.world_position)~='function' then return nil end
        if ALIVE and ALIVE[unit]==false then positions[unit]=nil;return nil end
        if type(Unit.alive)=='function' then
            local ok,alive=pcall(Unit.alive,unit)
            if not ok or alive~=true then positions[unit]=nil;return nil end
        else return nil end
        local row=positions[unit]
        if finite(t) and row then return row end
        local ok,x,y,z=pcall(function()
            local v=Unit.world_position(unit,1);return v.x,v.y,v.z
        end)
        distance_reads=distance_reads+1
        if not ok or not finite(x) or not finite(y) or not finite(z) then return nil end
        row={x,y,z}
        if finite(t) then positions[unit]=row end
        return row
    end
    function api:distance(a,b)
        local t=sync_frame()
        local x,y=position(a,t),position(b,t)
        if not x or not y then return nil end
        local distances=x.distances51
        local d=distances and distances[y]
        if d~=nil then
            counts.distance_hits51=(counts.distance_hits51 or 0)+1
            return d,'NATIVE_FRAME_FORECAST'
        end
        local dx,dy,dz=x[1]-y[1],x[2]-y[2],x[3]-y[3]
        d=math.sqrt(dx*dx+dy*dy+dz*dz)
        if finite(d) then
            if finite(t) then
                if not distances then distances=setmetatable({},{__mode='k'});x.distances51=distances end
                distances[y]=d
                if not y.distances51 then y.distances51=setmetatable({},{__mode='k'}) end
                y.distances51[x]=d
            end
            return d,'NATIVE_FRAME_FORECAST'
        end
    end
    function api:summary()
        local out={position_reads=distance_reads};for k,v in pairs(counts) do out[k]=v end;return out
    end
    -- Observation-only identity. Input admission still uses its own native checks.
    -- PlayerManager can replace the local player during the same main-clock tick.
    local function local_player_at(t)
        local manager=Managers and Managers.player
        local connection=Managers and Managers.connection
        local client=type(connection)=='table' and rawget(connection,'_client')
        if not manager or type(manager.local_player_safe)~='function' then return nil end
        local row=local_player_cache
        if finite(t) and client and row and row.manager==manager and row.connection==connection and row.client==client
            and row.accessor==manager.local_player_safe and not row.player.__deleted then
            local by_peer=type(manager)=='table' and rawget(manager,'_players_by_peer')
            local peers=by_peer and by_peer[row.peer]
            if peers and peers[1]==row.player then
                count52('local_player_hits')
                return row.player
            end
        end
        count52('local_player_reads')
        local ok,player=pcall(manager.local_player_safe,manager,1)
        local_player_cache=nil
        if not ok or not player or player.__deleted then return nil end
        -- HumanPlayer stores the same peer identity used by PlayerManager:player.
        local peer=type(player)=='table' and rawget(player,'_peer_id')
        if finite(t) and peer and client then
            local_player_cache={manager=manager,connection=connection,accessor=manager.local_player_safe,
                player=player,peer=peer,client=client}
        end
        return player
    end
    function api:local_player()
        return local_player_at(sync_frame())
    end
    -- Helpers are created once per provider, not once per forecast. Unknown
    -- remains a fresh record; do not share mutable results across contexts.
    local function protection_unknown(unit)
        local row=unit and rows[unit]
        if row then row.protection_r7=nil end
        return {state="UNKNOWN"}
    end
    local function protection_read(ext,method,arg)
        if not ext or type(ext[method])~="function" then return nil end
        counts.reads=counts.reads+1
        local ok,value=pcall(ext[method],ext,arg)
        if ok and type(value)=="boolean" then return value end
    end
    local function protection_native_signature(buff)
        local keywords=type(buff)=="table" and rawget(buff,"_keywords")
        if type(keywords)~="table" then return nil end
        return (keywords.resist_death and 1 or 0)+(keywords.unkillable and 2 or 0)
            +(keywords.invulnerable and 4 or 0)+(keywords.damage_immune and 8 or 0)
            +(keywords.stun_immune and 16 or 0)+(keywords.uninterruptible and 32 or 0)
    end
    local function protection_partial(buff)
        local reader=buff.stat_buffs
        if type(reader)~="function" then return nil end
        local native=CLASS and CLASS.BuffExtensionBase
        local stats
        if native and reader==native.stat_buffs and type(buff)=="table" then
            stats=rawget(buff,"_stat_buffs")
        else
            local ok,value=pcall(reader,buff)
            if ok then stats=value end
        end
        if type(stats)~="table" then return nil end
        -- BuffExtensionBase rebuilds this table IN PLACE, including between
        -- consumers in the same fixed tick. Cache the classification, not
        -- the table identity or a copy of the complete stats table.
        for i=1,#protection_stats do
            local v=stats[protection_stats[i]]
            if finite(v) and v>=0 and v<1 then return true end
        end
        return false
    end
    function api:protection(unit)
        local t=sync_frame()
        local player=local_player_at(t)
        if not player or player.remote or not unit or player.player_unit~=unit
            or (Unit and Unit.alive and not Unit.alive(unit)) then return protection_unknown(unit) end
        local buff=extension(unit,"buff_system")
        local health=extension(unit,"health_system")
        if not buff or type(buff.has_keyword)~="function" then return protection_unknown(unit) end
        local group=native_group(unit,"protection_r7",buff,t)
        local mask=protection_native_signature(buff)
        local partial=protection_partial(buff)
        local hu_native=type(health)=="table" and rawget(health,"_is_unkillable")
        local hi_native=type(health)=="table" and rawget(health,"_is_invulnerable")
        local hb_native=type(health)=="table" and rawget(health,"_buff_extension")
        if group and group.value and group.health==health and group.player==player
            and group.keyword_reader==buff.has_keyword and group.mask==mask
            and group.hu_native==hu_native and group.hi_native==hi_native and group.hb_native==hb_native
            and group.partial==partial then return group.value end
        local p={state="UNKNOWN"}
        for _,k in ipairs(protection_keywords) do
            p[k]=protection_read(buff,"has_keyword",k)
        end
        local hu=protection_read(health,"is_unkillable");local hi=protection_read(health,"is_invulnerable")
        if hu==true then p.unkillable=true elseif hu==nil and p.unkillable==false then p.unkillable=nil end
        if hi==true then p.invulnerable=true elseif hi==nil and p.invulnerable==false then p.invulnerable=nil end
        p.partial=partial
        if p.damage_immune==true then p.state="ACTIVE_DAMAGE_IMMUNITY"
        elseif p.unkillable==true then p.state="ACTIVE_DEATH_PROTECTION"
        elseif p.stun_immune==true then p.state="ACTIVE_STUN_PROTECTION"
        elseif p.uninterruptible==true then p.state="ACTIVE_INTERRUPT_PROTECTION"
        elseif p.partial==true or p.invulnerable==true then p.state="PARTIAL_DAMAGE_PROTECTION"
        elseif p.damage_immune==false and p.invulnerable==false and p.unkillable==false
            and p.stun_immune==false and p.uninterruptible==false and p.partial==false then p.state="NORMAL" end
        if group then group.value=p;group.health=health;group.player=player;group.keyword_reader=buff.has_keyword
            group.mask=mask;group.hu_native=hu_native;group.hi_native=hi_native;group.hb_native=hb_native;group.partial=partial end
        return p
    end
    -- Native HumanPlayer/BotPlayer:profile returns _profile. A different getter,
    -- player/unit replacement, or new profile identity requires a fresh read.
    -- The native reference stays private and projections read mutable fields
    -- on demand, including in-place equipment or talent edits.
    local function profile_for(player)
        if not player or player.__deleted or type(player.profile)~='function' then return nil end
        local t=sync_frame()
        local native=type(player)=='table' and rawget(player,'_profile')
        local row=profiles[player]
        if finite(t) and native and row and row.profile==native and row.accessor==player.profile
            and row.unit==player.player_unit then
            count52('profile_hits')
            return row.profile,row
        end
        count52('profile_reads')
        local ok,profile=pcall(player.profile,player)
        if not ok or type(profile)~='table' then profiles[player]=nil;return nil end
        row={profile=profile,accessor=player.profile,unit=player.player_unit}
        if finite(t) and profile==native then profiles[player]=row end
        return profile,row
    end
    local function class_of(profile)
        local archetype=profile.archetype
        local name=type(archetype)=='table' and archetype.name or archetype
        return type(name)=='string' and name or nil
    end
    function api:player_labels(player)
        local profile=profile_for(player)
        if profile then return class_of(profile),type(profile.name)=='string' and profile.name or nil end
    end
    local function weapon_template(item)
        local name=type(item)=='table' and item.weapon_template
        return type(name)=='string' and name or nil
    end
    function api:player_build(player,include_talents)
        local profile,row=profile_for(player)
        if not profile then return nil end
        local loadout=type(profile.loadout)=='table' and profile.loadout
        local primary=loadout and weapon_template(loadout.slot_primary) or nil
        local secondary=loadout and weapon_template(loadout.slot_secondary) or nil
        if row.primary~=primary then
            row.primary=primary
            row.primary_family=primary and primary:gsub('_m%d+$','') or nil
        end
        if row.secondary~=secondary then
            row.secondary=secondary
            row.secondary_family=secondary and secondary:gsub('_m%d+$','') or nil
        end
        local build={class=class_of(profile),has_loadout=loadout~=false,primary=primary,secondary=secondary,
            primary_family=row.primary_family,secondary_family=row.secondary_family}
        if include_talents and type(profile.talents)=='table' then
            local talents={}
            for name,value in pairs(profile.talents) do
                local kind=type(value)
                if kind=='table' then
                    talents[name]={tier=type(value.tier)=='number' and value.tier or nil,
                        node_name=type(value.node_name)=='string' and value.node_name or nil}
                elseif kind=='boolean' or kind=='number' or kind=='string' then talents[name]=value end
            end
            build.talents=talents
        end
        return build
    end
    function api:player_equipment(player)
        local profile=profile_for(player)
        if not profile then return nil end
        local gear={}
        -- View-facing index only. Account mutations still check native inventory.
        local function collect(loadout)
            for _,item in pairs(type(loadout)=='table' and loadout or {}) do
                local id=type(item)=='table' and item.gear_id or type(item)=='string' and item
                if type(id)=='string' or type(id)=='number' and finite(id) then gear[id]=true end
            end
        end
        collect(profile.loadout)
        collect(profile.loadout_item_ids)
        return gear
    end
    function api:get(t)
        -- One coherent native clock sample for this observation. The public
        -- local_player accessor still synchronizes when used independently.
        local frame=sync_frame()
        t=tonumber(t) or frame
        local reusable=finite(t)
        t=reusable and t or 0
        local player=local_player_at(frame)
        local unit=player and player.player_unit or nil
        if unit and Unit and type(Unit.alive)=='function' then
            local ok,alive=pcall(Unit.alive,unit)
            if not ok or not alive then unit=nil end
        end
        local scan=tonumber(core._last_scan_t) or -100
        local ranked=core._threat_ranked
        local threat_count=type(ranked)=='table' and #ranked or nil
        local scan_age=math.max(0,t-scan)
        local manual_block=core._physical_rmb_held==true
        local auto_block=core._auto_block_active==true
        local combat=core._state_mission_combat==true
        local target=core._smart_melee_target_unit
        if reusable and cached and t==at and cached_player==player and cached.player_unit==unit
            and cached.scan_age==scan_age and cached.threat_count==threat_count
            and cached.manual_block==manual_block and cached.auto_block==auto_block
            and cached.combat==combat and cached.current_target==target then return cached end
        if identity_seen and (identity_player~=player or identity_unit~=unit) then
            epoch=epoch+1;clear()
        end
        identity_seen=true;identity_player,identity_unit=player,unit
        at=t;cached_player=player
        cached={at=t,epoch=epoch,player_unit=unit,
            scan_age=scan_age,threats_fresh=scan>=0 and t>=scan and t-scan<=.30,
            manual_block=manual_block,auto_block=auto_block,combat=combat,
            current_target=target,threat_count=threat_count}
        return cached
    end
    function api:reset() cached=nil;at=-100;epoch=epoch+1;clear();frame_t=nil;frame_scene=nil;identity_seen=false;identity_player=nil;identity_unit=nil;last_begin_t=nil;last_begin_scene=nil end
    return api
end
return M
