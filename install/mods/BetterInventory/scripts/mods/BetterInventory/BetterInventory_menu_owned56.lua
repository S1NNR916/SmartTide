local Promise = require("scripts/foundation/utilities/promise")
local Menu = {}
Menu.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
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
function Menu.view_current102(view)
    local parent=view and view._parent
    local ui=Managers and Managers.ui
    if not parent or parent._current_view_state~='main_menu' or parent._events_registered~=true
        or parent._continue or parent._character_create or parent._wait_for_character_profile_upload
        or parent._wait_for_character_profile_delete or parent._profiles_are_syncing
        or call(ui,'view_active','main_menu_view')~=true
        or call(ui,'view_instance','main_menu_view')~=view
        or type(ui.is_view_closing)~='function' then return false end
    local checked,closing=pcall(ui.is_view_closing,ui,'main_menu_view')
    return checked and not closing
end
function Menu.ready(view)
    if not Menu.view_current102(view) then return false end
    local parent=view._parent
    if parent._wait_for_selected_profile or parent._character_is_syncing
        or call(Managers.ui,'active_top_view')~='main_menu_view' then return false end
    local save_account,account=Menu.native85.account_scope85()
    return account~=nil and save_account~=nil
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
function Menu.scope(view,owner,context,guard,operation)
    if type(operation)~='table' or type(operation.lease_current88)~='function'
        or not Menu.ready(view,true) or not unique(view._parent._profiles,owner)
        or not guard or type(guard.scope)~='function' or type(guard.has_pending)~='function' then return nil end
    local parent=view._parent
    local save_account,account,backend,save,auth=Menu.native85.account_scope85()
    if not account then return nil end
    local env=rawget(_G,'BACKEND_ENV')
    local ds=Managers.data_service
    local profiles,gear=ds and ds.profiles,ds and ds.gear
    if not profiles or type(profiles.fetch_profile)~='function' or not gear
        or type(gear.fetch_gear)~='function' or type(gear.invalidate_gear_cache)~='function' then return nil end
    local guard_scope=guard.scope()
    if not guard_scope or type(guard_scope.with_owned_call)~='function' then return nil end
    local s={owner=owner,view=view,parent=parent,stage88='OPTIONAL_READ'}
    local selected107=id(view._selected_profile)
    local observed,closed,retired
    local reads={}
    function s.lease_current88()
        return not retired and operation.lease_current88()==true
    end
    function s.account_current88()
        if retired or not s.lease_current88() then return false end
        local d,a,b,sv,g=Menu.native85.account_scope85()
        return a==account and d==save_account and b==backend and sv==save and g==auth
            and rawget(_G,'BACKEND_ENV')==env and Managers.data_service==ds
            and ds.profiles==profiles and ds.gear==gear
    end
    function s.read_current102()
        return not closed and s.account_current88() and context()==true and Menu.view_current102(view)
            and view._parent==parent and unique(parent._profiles,owner)~=nil
    end
    function s.valid()
        return s.read_current102() and Menu.ready(view)
    end
    function s.point_loss107()
        if retired or not s.lease_current88() then return 'lease_retired' end
        if not s.account_current88() then return 'account_or_service_changed' end
        if id(view._selected_profile)~=selected107 then return 'selected_character_changed' end
        if closed or not Menu.view_current102(view) then return 'menu_closed_or_sync' end
        if parent._wait_for_selected_profile or parent._character_is_syncing then return 'selection_sync' end
        if call(Managers.ui,'active_top_view')~='main_menu_view' then return 'top_view_changed' end
        if not unique(parent._profiles,owner) then return 'roster_changed' end
    end
    function s.mark_stage88(read_only)
        if retired then return end
        if operation.protected88 then return end
        if read_only==true then
            s.stage88='OPTIONAL_READ'
        elseif read_only=='qualification89' then
            s.stage88='READ_ONLY_MUTATION_QUALIFICATION89'
        else
            operation.protected88=true
            s.stage88='UNCLASSIFIED_COMPOSITE89'
        end
    end
    function s.can_retire89()
        return s.lease_current88() and not operation.protected88 and not operation.mutation_entered89
            and (s.stage88=='OPTIONAL_READ' or s.stage88=='READ_ONLY_MUTATION_QUALIFICATION89')
    end
    function s.begin_mutation88(kind)
        if not s.valid() then return false end
        operation.protected88=true;operation.readable86=false;operation.read_deadline86=nil
        operation.mutation_entered89=true
        s.stage88=kind or 'NATIVE_CALL_ENTERED'
        return true
    end
    function s.begin_settlement89(kind)
        if not operation.mutation_entered89 or not s.account_current88() then return false end
        operation.protected88=true;operation.readable86=false;operation.read_deadline86=nil
        s.stage88=kind or 'AUTHORITATIVE_SETTLEMENT89'
        return true
    end
    function s.read88(native,kind,essential)
        local function current()
            return essential==true and s.account_current88() or essential~=true and s.read_current102()
        end
        if s.reads_closed88 or not current() or not promised(native) then return reject('MENU56_READ_UNAVAILABLE88') end
        if essential then s.stage88='AUTHORITATIVE_READBACK_PENDING' end
        local count=0;for _ in pairs(reads) do count=count+1 end
        if count>=8 then return reject('MENU56_READ_BOUND88') end
        local work={native=native,promise=Promise.new(),deadline=operation.clock88()+45,essential=essential==true,kind=kind}
        local consumer=work.promise
        reads[work]=true
        function work.finish(ok,value)
            if not reads[work] then return end
            reads[work]=nil
            local promise=work.promise
            work.native=nil;work.child=nil;work.promise=nil;work.finish=nil
            if not promise:is_pending() then return end
            if ok and current() then
                if essential and not retired then s.stage88='READBACK_RECEIVED_NOT_SETTLED' end
                promise:resolve(value)
            else
                if essential and not retired then s.stage88='READBACK_UNRESOLVED' end
                promise:reject(ok and 'MENU56_READ_CONTEXT_CHANGED88' or value)
            end
        end
        local ok,child=pcall(native.next,native,function(value)
            if work.finish then work.finish(true,value) end
        end,function(err)
            if work.finish then work.finish(false,err or 'MENU56_READ_FAILED88') end
        end)
        if not ok then work.finish(false,'MENU56_READ_ATTACH_FAILED88')
        elseif work.finish then work.child=child end
        return consumer
    end
    function s.pump88(now,reason,close_all)
        if close_all then s.reads_closed88=true end
        for work in pairs(reads) do
            local native,child=work.native,work.child
            local canceled=native and type(native.is_canceled)=='function' and native:is_canceled()
                or child and type(child.is_canceled)=='function' and child:is_canceled()
            local valid=work.essential and s.account_current88() or not work.essential and s.read_current102()
            if retired or close_all or reason and not work.essential or not valid or canceled or now>=work.deadline
                or not work.promise:is_pending() then
                work.finish(false,reason or canceled and 'MENU56_READ_CANCELED88' or 'MENU56_READ_RETIRED88')
            end
        end
    end
    function s.close_view88(reason)
        if closed then return end
        closed=true;observed=nil;view=nil;parent=nil;s.view=nil;s.parent=nil;context=nil
        s.pump88(operation.clock88(),reason or 'MENU56_VIEW_RETIRED88')
    end
    function s.retire88(reason)
        if retired then return end
        retired=true;s.close_view88(reason)
        s.pump88(operation.clock88(),reason)
        profiles=nil;gear=nil;ds=nil;guard_scope=nil;backend=nil;save=nil;auth=nil
        s.stage88='TERMINAL'
    end
    function s.profile()
        return s.valid() and id(observed)==owner and observed or nil
    end
    function s.refresh_profile()
        observed=nil
        if not s.valid() then return reject('MENU56_CONTEXT_CHANGED') end
        local p=call(profiles,'fetch_profile',owner)
        if not promised(p) then return reject('MENU56_PROFILE_READ_UNAVAILABLE') end
        return s.read88(p,'profile'):next(function(profile)
            if not s.read_current102() or id(profile)~=owner or type(profile.loadout)~='table' then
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
            if not s.read_current102() then return reject('MENU56_CONTEXT_CHANGED') end
            local p=call(gear,'fetch_gear')
            if not promised(p) then return reject('MENU56_GEAR_READ_UNAVAILABLE') end
            return s.read88(p,'gear'):next(function(raw)
                if not s.read_current102() or observed~=profile or type(raw)~='table' then return reject('MENU56_SNAPSHOT_UNVERIFIED') end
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
        return s.read88(p,'roster'):next(function(result)
            if not s.read_current102() or type(result)~='table' or type(result.profiles)~='table'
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
        local entered=false
        local function dispatch89()
            if not s.begin_mutation88('NATIVE_CALL_ENTERED') then return reject('MENU56_NATIVE_WRITE_FENCED') end
            entered=true
            operation.native_pending89=(operation.native_pending89 or 0)+1
            local native=fn()
            if not promised(native) then
                operation.native_unknown89=true
                return reject('MENU56_NATIVE_WRITE_UNKNOWN')
            end
            local settled=false
            local function observe(ok)
                if settled then return end;settled=true
                operation.native_pending89=operation.native_pending89-1
                if not retired then s.stage88=ok and 'NATIVE_RESULT_OBSERVED' or 'NATIVE_RESULT_UNKNOWN' end
            end
            local attached=pcall(native.next,native,function()observe(true)end,function()observe(false)end)
            if not attached then operation.native_unknown89=true end
            return native
        end
        local ok,p=pcall(guard_scope.with_owned_call,dispatch89,s)
        if not ok or not promised(p) then
            if entered then operation.native_unknown89=true;s.stage88='NATIVE_RESULT_UNKNOWN' end
            return reject('MENU56_NATIVE_WRITE_UNKNOWN')
        end
        return p
    end
    -- Only the actual native observer or a verified terminal composite may
    -- complete this owner. An exception/unusable native return is not a result.
    function s.terminal_ready89()
        return s.lease_current88() and not operation.native_unknown89
            and (operation.native_pending89 or 0)==0 and guard.has_pending()==false
    end
    function s.claim88(fn)
        if not s.valid() or guard.has_pending()~=false then return reject('MENU56_CLAIM_CONTEXT_CHANGED88') end
        return guard_scope.with_owned_call(fn,s)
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
        if not s.begin_mutation88('LOCAL_PROFILE_UPDATE') then return false end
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
