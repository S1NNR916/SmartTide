local Promise = require("scripts/foundation/utilities/promise")
local Menu = {}
local function id(p)
    return type(p)=='table' and type(p.character_id)=='string' and p.character_id~='' and p.character_id or nil
end
local function call(object,method,...)
    if not object or type(object[method])~='function' then return nil end
    local ok,v=pcall(object[method],object,...)
    if ok then return v end
end
local function reject(reason) return Promise.rejected({description=reason}) end
local function promised(p) return p and type(p.next)=='function' and type(p.catch)=='function' end
local function unique(profiles,owner)
    local found
    for _,p in ipairs(type(profiles)=='table' and profiles or {}) do
        if id(p)==owner then if found then return nil end;found=p end
    end
    return found
end
function Menu.ready(view,starting)
    local parent=view and view._parent
    local ui=Managers and Managers.ui
    if not parent or parent._current_view_state~='main_menu' or parent._events_registered~=true
        or parent._continue or parent._character_create or parent._wait_for_character_profile_upload
        or parent._wait_for_character_profile_delete or parent._profiles_are_syncing or parent._character_is_syncing
        or call(ui,'active_top_view')~='main_menu_view' or call(ui,'view_active','main_menu_view')~=true
        or call(ui,'view_instance','main_menu_view')~=view
        or type(ui.is_view_closing)~='function' then return false end
    local checked,closing=pcall(ui.is_view_closing,ui,'main_menu_view')
    if not checked or closing then return false end
    if starting and parent._wait_for_selected_profile then return false end
    local backend=Managers and Managers.backend
    local save=Managers and Managers.save
    local account=call(backend,'account_id');local save_account=call(save,'save_data_account_id')
    return call(backend,'authenticated')==true and type(account)=='string' and account~='' and account~='default'
        and save_account~=nil and tostring(save_account)~='' and tostring(save_account)~='default'
        and type(parent._profiles)=='table' and type(parent._set_profiles)=='function'
        and type(parent._set_selected_profile)=='function'
end
function Menu.roster(view,enabled)
    if not Menu.ready(view,true) then return nil end
    local rows,seen={},{}
    for _,p in ipairs(view._parent._profiles) do
        local owner=id(p)
        if not owner or seen[owner] then return nil end
        seen[owner]=true
        if enabled(p) then rows[#rows+1]=owner end
    end
    table.sort(rows)
    return rows
end
function Menu.choose(rows,ledger,last,now)
    if type(rows)~='table' or #rows==0 then return nil end
    local start=0
    for i,owner in ipairs(rows) do if owner==last then start=i;break end end
    for n=1,#rows do
        local owner=rows[(start+n-1)%#rows+1]
        if (ledger[owner] or 0)<=now then return owner end
    end
end
function Menu.scope(view,owner,context,guard)
    if not Menu.ready(view,true) or not unique(view._parent._profiles,owner)
        or not guard or type(guard.scope)~='function' or type(guard.has_pending)~='function' then return nil end
    local parent=view._parent
    local backend,save,ds=Managers.backend,Managers.save,Managers.data_service
    local account,save_account=call(backend,'account_id'),call(save,'save_data_account_id')
    local profiles,gear=ds and ds.profiles,ds and ds.gear
    if not profiles or type(profiles.fetch_profile)~='function' or not gear
        or type(gear.fetch_gear)~='function' or type(gear.invalidate_gear_cache)~='function' then return nil end
    local guard_scope=guard.scope()
    if not guard_scope or type(guard_scope.with_owned_call)~='function' then return nil end
    local s={owner=owner,view=view,parent=parent}
    local observed
    function s.valid()
        return context()==true and Menu.ready(view,false) and view._parent==parent and Managers.backend==backend
            and Managers.save==save and Managers.data_service==ds and ds.profiles==profiles and ds.gear==gear
            and call(backend,'account_id')==account and call(save,'save_data_account_id')==save_account
            and unique(parent._profiles,owner)~=nil
    end
    function s.profile()
        return s.valid() and id(observed)==owner and observed or nil
    end
    function s.refresh_profile()
        observed=nil
        if not s.valid() then return reject('MENU56_CONTEXT_CHANGED') end
        local p=call(profiles,'fetch_profile',owner)
        if not promised(p) then return reject('MENU56_PROFILE_READ_UNAVAILABLE') end
        return p:next(function(profile)
            if not s.valid() or id(profile)~=owner or type(profile.loadout)~='table' then
                return reject('MENU56_PROFILE_OWNER_UNVERIFIED')
            end
            observed=profile
            return profile
        end)
    end
    function s.snapshot()
        if not s.valid() then return reject('MENU56_CONTEXT_CHANGED') end
        local ok=pcall(gear.invalidate_gear_cache,gear)
        if not ok then return reject('MENU56_GEAR_INVALIDATION_FAILED') end
        return s.refresh_profile():next(function(profile)
            local p=call(gear,'fetch_gear')
            if not promised(p) then return reject('MENU56_GEAR_READ_UNAVAILABLE') end
            return p:next(function(raw)
                if not s.valid() or observed~=profile or type(raw)~='table' then return reject('MENU56_SNAPSHOT_UNVERIFIED') end
                return {profiles={profile},gear=raw,owner_scoped66=true}
            end)
        end)
    end
    -- The local mutation snapshot contains exactly one owner; it is not
    -- an account-wide progression roster. Read the native account snapshot
    -- through the existing scope without activating another operative.
    function s.global_snapshot66()
        if not s.valid() then return reject('MENU56_CONTEXT_CHANGED') end
        local p=call(profiles,'fetch_all_profiles')
        if not promised(p) then return reject('GLOBAL_ROSTER_READ_UNAVAILABLE66') end
        return p:next(function(result)
            if not s.valid() or type(result)~='table' or type(result.profiles)~='table'
                or type(result.gear)~='table' then return reject('GLOBAL_ROSTER_READ_UNAVAILABLE66') end
            local seen={}
            for _,profile in ipairs(result.profiles) do
                local cid=id(profile)
                if not cid or seen[cid] or not unique(parent._profiles,cid) then return reject('GLOBAL_ROSTER_CHANGED66') end
                seen[cid]=true
            end
            for _,profile in ipairs(parent._profiles) do
                if not seen[id(profile)] then return reject('GLOBAL_ROSTER_CHANGED66') end
            end
            return result
        end)
    end
    function s.dispatch(fn)
        if not s.valid() or guard.has_pending()~=false then return reject('MENU56_NATIVE_WRITE_FENCED') end
        local ok,p=pcall(guard_scope.with_owned_call,fn)
        if not ok or not promised(p) then return reject('MENU56_NATIVE_WRITE_UNKNOWN') end
        return p
    end
    function s.equip(slot,entry)
        if type(entry)~='table' or (entry.character_id or entry.owner)~=owner
            or (entry.character_id~=nil and entry.owner~=nil and entry.character_id~=entry.owner)
            or type(entry.gear_id)~='string'
            or type(profiles.equip_items_in_slots)~='function' then return reject('MENU56_EQUIP_OWNER_UNVERIFIED') end
        return s.dispatch(function()return profiles:equip_items_in_slots(owner,{[slot]=entry.gear_id},{})end)
    end
    -- Use the real StateMainMenu methods, never replace the local player with a fake owner.
    -- Before retirement of an equipped item, update the menu's actual owner profile.
    function s.sync_profile(profile)
        if not s.valid() or id(profile)~=owner or profile~=observed then return false end
        local selected=id(parent._selected_profile)
        if not selected then return false end
        local rows={}
        for i,p in ipairs(parent._profiles) do rows[i]=id(p)==owner and profile or p end
        local ok=pcall(parent._set_profiles,parent,rows)
        if not ok or not s.valid() or unique(parent._profiles,owner)~=profile then return false end
        if id(parent._selected_profile)~=selected then return false end
        if selected==owner then
            ok=pcall(parent._set_selected_profile,parent,profile)
            if not ok or parent._selected_profile~=profile then return false end
        end
        return s.valid()
    end
    return s
end
return Menu
