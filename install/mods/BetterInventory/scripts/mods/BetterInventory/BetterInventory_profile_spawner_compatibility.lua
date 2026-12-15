local Compatibility = {}

-- LobbyView reuses a UIProfileSpawner after calling destroy() when its weapon
-- presentation changes. UIProfileSpawner.destroy() releases and nils the
-- single-item loader, while spawn_profile() assumes init/reset already owns a
-- live loader. Reinitialize only at that impossible-after-init boundary. This
-- preserves native profile loading and every third-party spawn_profile hook.
local function prepare_reused_spawner(profile_spawner)
	if type(profile_spawner) ~= "table"
		or profile_spawner._single_item_profile_loader ~= nil
		or type(profile_spawner._reference_name) ~= "string"
		or type(profile_spawner._item_definitions) ~= "table"
		or type(profile_spawner.reset) ~= "function" then
		return false
	end

	profile_spawner:reset()

	return profile_spawner._single_item_profile_loader ~= nil
end

Compatibility.prepare_reused_spawner = prepare_reused_spawner

-- Gear overrides are sent as itemRef UUIDs. Package loaders instead
-- index their own dictionary by master key. Repair only an exact mapping,
-- in a copy used for presentation. Unknown data still reaches native error
-- reporting, and is never promoted to physical ownership evidence.
local function lookup108(dict,value,kind)
    local object=type(value)=='table' and value
    local id=object and object.name or value
    if id=='' then return value,true end
    if type(id)~='string' then return value,false end
    local known=rawget(dict,id)
    if known then
        return value,type(known)=='table' and known.name==id and (not kind or known.item_type==kind)
    end
    if not kind or #id~=36 or not id:match('^%x+%-%x+%-%x+%-%x+%-%x+$') then return value,false end
    local services=Managers and Managers.data_service
    local service=services and services.gear
    local cache=service and service._cached_gear_list
    local gear=type(cache)=='table' and rawget(cache,id)
    if type(gear)~='table' or gear.uuid and gear.uuid~=id or service._backend_gear_promise then return value,false end
    local master=type(gear.masterDataInstance)=='table' and gear.masterDataInstance.id
    local target=type(master)=='string' and rawget(dict,master)
    if type(target)~='table' or target.name~=master or target.item_type~=kind
        or type(target.resource_dependencies)~='table' then return value,false end
    if object then
        local raw=rawget(object,'__gear')
        if object.gear_id~=id or rawget(object,'__temp_overrides') or rawget(object,'__original_gear_id')
            or type(raw)~='table' or type(raw.masterDataInstance)~='table' or raw.masterDataInstance.id~=master then
            return value,false
        end
        return setmetatable({name=master},{__index=object}),true
    end
    return master,true
end

local function attachments108(dict,node,slot,depth)
    if depth>16 then return node,false end
    local copy,valid=nil,true
    for key,value in pairs(node) do
        local replacement,known=value,true
        if key=='item' then
            local kind=(slot=='slot_trinket_1' or slot=='slot_trinket_2') and 'WEAPON_TRINKET' or nil
            replacement,known=lookup108(dict,value,kind)
        elseif type(value)=='table' then
            replacement,known=attachments108(dict,value,key,depth+1)
        end
        if not known then valid=false end
        if replacement~=value then
            if not copy then
                copy={}
                for k,v in pairs(node) do copy[k]=v end
            end
            copy[key]=replacement
        end
    end
    return copy or node,valid
end
function Compatibility.package_view108(item,dict)
    if type(item)~='table' or type(dict)~='table' or type(item.name)~='string'
        or type(rawget(dict,item.name))~='table' then return item,false end
    local skin,attachments=item.slot_weapon_skin,item.attachments
    local shown,tree,skin_ok,tree_ok=skin,attachments,true,true
    if type(skin)=='table' then
        local native=type(skin.name)=='string' and rawget(dict,skin.name)
        skin_ok=type(native)=='table' and native.name==skin.name and native.item_type=='WEAPON_SKIN'
    elseif skin then shown,skin_ok=lookup108(dict,skin,'WEAPON_SKIN') end
    if type(attachments)=='table' then tree,tree_ok=attachments108(dict,attachments,nil,0)
    elseif attachments then tree_ok=false end
    if shown==skin and tree==attachments then return item,skin_ok and tree_ok end
    local view=setmetatable({slot_weapon_skin=shown,attachments=tree},{__index=item})
    return view,skin_ok and tree_ok
end
local function present108(item,dict)
    if type(item)~='table' or not (item.slot_weapon_skin or item.attachments)
        or rawget(item,'__original_gear_id') or rawget(item,'__temp_overrides') then return item end
    local ok,view=pcall(Compatibility.package_view108,item,dict)
    return ok and view or item
end
local function install_views108(mod)
    local loader=require('scripts/managers/ui/ui_character_profile_package_loader')
    local packages=require('scripts/loading/package_synchronizer_client')
    local icons=require('scripts/ui/item_icon_loader_ui')
    local master=require('scripts/backend/master_items')
    mod:hook(loader,'load_slot_item',function(original,self,slot,item,...)
        return original(self,slot,present108(item,self._item_definitions),...)
    end)
    mod:hook(packages,'_resolve_item_packages',function(original,self,items,...)
        local mapped
        for key,item in pairs(items) do
            local view=present108(item,self._item_definitions)
            if view~=item then
                if not mapped then
                    mapped={}
                    for k,v in pairs(items) do mapped[k]=v end
                end
                mapped[key]=view
            end
        end
        return original(self,mapped or items,...)
    end)
    mod:hook(icons,'load_icon',function(original,self,item,...)
        if type(item)~='table' or not (item.slot_weapon_skin or item.attachments) then return original(self,item,...) end
        local ok,dict=pcall(master.get_cached)
        return original(self,ok and present108(item,dict) or item,...)
    end)
end

Compatibility.install = function(mod, UIProfileSpawner)
	if type(mod) ~= "table"
		or type(mod.hook) ~= "function"
		or type(UIProfileSpawner) ~= "table"
		or type(UIProfileSpawner.spawn_profile) ~= "function" then
		return false
	end

    install_views108(mod)
	mod:hook(UIProfileSpawner, "spawn_profile", function(func, profile_spawner, ...)
		prepare_reused_spawner(profile_spawner)

		return func(profile_spawner, ...)
	end)

	return true
end

return Compatibility
