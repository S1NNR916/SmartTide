local M={}

local function shared()
    local core=get_mod('SmartCombatCore')
    return core and core.smart_damage44
end

function M.install(mod,before_report,after_report,local_unit,contained,trace,processed,profiles)
    local function before(...)
        local began=trace and trace.start()
        local ok,measurement=contained('add_attack_result',pcall(before_report,...))
        if trace then trace.finish('attack before',began) end
        if ok then return measurement end
    end
    local function after(...)
        local began=trace and trace.start()
        contained('add_attack_result',pcall(after_report,...))
        if trace then trace.finish('attack after',began) end
    end

    local function after_native(manager,profile,target,attacker,weak,damage,result,kind,measurement,...)
        after(manager,profile,target,attacker,weak,damage,result,kind,measurement)
        return ...
    end
    mod._smart_damage44_adapter={before=before,after=after,owner=local_unit,processed=processed,profiles=profiles}
    local add=mod:hook('AttackReportManager','add_attack_result',function(func,manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...)
        local bridge=shared()
        if bridge and bridge.owns_reports and bridge:owns_reports() then
            return func(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...)
        end
        local measurement=before(profile,target,attacker,weak,damage,result,kind,eff,crit)
        return after_native(manager,profile,target,attacker,weak,damage,result,kind,measurement,
            func(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...))
    end)
    mod:hook_safe('AttackReportManager','_process_attack_result',function(_,record)
        local bridge=shared()
        if not (bridge and bridge.owns_processed and bridge:owns_processed()) then
            contained('_process_attack_result',pcall(processed,record))
        end
    end)
    return add~=false
end

return M
