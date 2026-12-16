-- Only read literal sweep descriptors and exported animation matrices.
-- This does not execute template factories, player physics or damage code.
local root,native,registry=arg[1],arg[2],assert(loadfile(arg[3]))()
local reach_api=assert(loadfile(root..'/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeReach.lua'))()
local function read(path)
    local f=assert(io.open(native..'/'..path,'rb'))
    local src=f:read('*a')
    f:close()
    return (src:gsub('^\239\187\191',''))
end
local function number(src,key)
    local literal=src:match('\n%s*'..key..' = ([^,\n]+)')
    if literal then return assert(tonumber(literal),key..' '..literal) end
end
local function literal(value,env)
    if value then return assert(load('return '..value,'literal','t',env or {}))() end
end
local settings=read('scripts/settings/equipment/action_sweep_settings.lua')
local reach=reach_api.new(function(path)
    assert(path:match('^content/[%w_/]+$'))
    return assert(load(read(path..'.lua'),'@'..path,'t',{}))()
end,{sweep_width_mod=assert(number(settings,'sweep_width_mod')),
    sweep_height_mod=assert(number(settings,'sweep_height_mod')),
    sweep_range_mod=assert(number(settings,'sweep_range_mod'))})
local names={}
for name,row in pairs(registry) do
    if row.classification=='PLAYER_MELEE' then names[#names+1]=name end
end
table.sort(names)
print('template,action,start,end,offset,total_time,tracks,exported_envelope,status')
for _,name in ipairs(names) do
    local tpl={name=name}
    local src=read(registry[name].source)
    local count=0
    for key,body in src:gmatch('\n\t(action_%w[%w_]*) = (%b{})') do
        if body:match('\n\t\tkind = "sweep"') then
            local a={kind='sweep'}
            for _,field in ipairs({'damage_window_start','damage_window_end','total_time','action_time_offset',
                'width_mod','range_mod','height_mod','sphere_radius'}) do a[field]=number(body,field) end
            a.use_sphere_sweep=body:find('use_sphere_sweep = true',1,true)~=nil
            local box=body:match('weapon_box = (%b{})')
            local ref=body:match('weapon_box = ([%w_]+),')
            if ref then box=src:match('local '..ref..' = (%b{})') end
            a.weapon_box=literal(box)
            a.sweeps=literal(body:match('\n\t\tsweeps = (%b{})'))
            local r,reason=reach:action(a,tpl)
            local state=reason or 'unknown'
            if r then
                local data=reach.cache[a]
                assert(r>0 and r<math.huge and #data.geometry>0)
                for _,track in ipairs(data.geometry) do
                    local first=assert(track.frames[1])
                    assert(reach:contains24(a,tpl,first.x,first.y,first.z))
                    assert(not reach:contains24(a,tpl,first.x,first.y,first.z,a.damage_window_end+.0001))
                end
                state='exported-path'
            end
            count=count+1
            print(table.concat({name,key,a.damage_window_start or '',a.damage_window_end or '',
                a.action_time_offset or '',a.total_time or '',a.sweeps and #a.sweeps or 0,
                r and string.format('%.6f',r) or '',state},','))
        end
    end
    assert(count>0,name..' missing literal sweeps')
end
