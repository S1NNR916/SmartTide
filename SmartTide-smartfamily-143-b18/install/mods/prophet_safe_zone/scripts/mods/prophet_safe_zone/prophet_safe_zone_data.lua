local mod = get_mod("prophet_safe_zone")

local function check(id, value, extra)
    local item={setting_id=id,type="checkbox",default_value=value}
    if extra then item.tooltip=extra end
    return item
end
local function num(id,default,lo,hi)
    return {setting_id=id,type="numeric",default_value=default,range={lo,hi}}
end
local function group(id,children,description)
    return {setting_id=id,type="group",sub_widgets=children,tooltip=description}
end
return {
    name=mod:localize("mod_name"),
    description=mod:localize("mod_description"),
    is_togglable=true,
    options={widgets={
        group("group_ring",{
            check("show_ring",true),
            check("use_saferoute_green",true),
            num("color_r",90,0,255),num("color_g",230,0,255),num("color_b",110,0,255),
            num("fill_opacity",35,5,100),num("height_offset_cm",8,1,50)
        }),
        group("group_cover",{
            check("show_cover_area",true,"show_cover_area_description"),
            check("show_cover_status",true),
            check("warn_leaving_cover",true),
            check("lock_cover_movement",false,"lock_cover_movement_description")
        }),
        group("group_navigation",{
            check("show_safe_route",true,"show_safe_route_description"),
            check("show_route_eta",true),
            check("fallback_pillar_arrow",true)
        }),
        group("group_pillars",{
            check("show_push_countdown",true,"show_push_countdown_description")
        }),
        group("group_hud",{
            check("show_attack_cue",true),
            check("show_end_cue",true)
        }),
        group("group_countdown",{
            check("show_countdown",true),
            num("countdown_position",30,5,50),
            num("countdown_size",30,16,60)
        },"group_countdown_description"),
        group("group_advanced",{
            check("show_beams",false),
            check("beam_pulse_final",false,"beam_pulse_final_description"),
            num("beam_color_r",40,0,255),num("beam_color_g",120,0,255),
            num("beam_color_b",255,0,255),num("beam_width_cm",100,30,300),
            num("beam_height_m",35,10,80),
            check("show_pillar_arrow",false,"show_pillar_arrow_description"),
            num("arrow_radius",120,60,400)
        }),
        check("debug_log",false,"debug_log_description"),
    }}
}
