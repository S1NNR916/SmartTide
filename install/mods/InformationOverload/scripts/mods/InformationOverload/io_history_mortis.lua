-- Mortis category inside Match History: at most one page of summary rows and
-- one selected detail are opened at a time.
local mod=get_mod("information_overload")
local PL=mod.io_locale_pl
local base="InformationOverload/scripts/mods/InformationOverload/"
local D=mod:io_dofile(base.."io_view_definitions")
local Overview=mod:io_dofile(base.."io_overview")
local Records=mod:io_dofile(base.."records")
local History=mod:io_dofile(base.."history_presentation")
local Score=mod:io_dofile(base.."scoreboard")
local P=mod:io_dofile(base.."io_data_people")
local DASH,C=Overview.dash,D.c
local PAGE=18

local function clock(n)return type(n)=="number"and Score.clock(n)or DASH end
local function number(n)return Overview.compact(n,true)end
local function mission(run)
 local name=run.mission_display_name or run.mission_name and Records.mission_display_name(run.mission_name)
 if not name or name==PL["Unknown mission"]then name=run.mission_name or PL["Mortis Trials"]end
 return name..(run.arena and " - "..run.arena or "")
end
local function result(run)
 if run.result=="won"then return PL["Victory"],C.gold end
 if run.result=="lost"then return PL["Defeat"],C.bad end
 return DASH,C.muted
end
local function operative(row,id)
 return row.name or row.steam_name or id or DASH
end
local function class(id)return id and Records.class_name(id)or DASH end
local function difficulty(run)
 local native=run.difficulty
 if native==nil then return DASH end
 local name=History.difficulty_short({mode="mortis",difficulty=native})
 return name==PL["Unknown Difficulty"]and tostring(native)or name
end
local function columns(view,cv,y,widths,values,dim,result_color)
 local x=D.left+8
 for i,w in ipairs(widths)do
  local s=view:_fit(values[i]or DASH,14,w-8)
  cv:text(s,x,y,w-6,32,14,i==6 and result_color or dim and C.muted or C.value)
  x=x+w
 end
end
local WIDTH={134,192,154,112,112,113,62,97,77,107}
local HEAD={PL["Date"],PL["Map"],PL["Operative"],PL["Class"],PL["Difficulty"],PL["Result"],
 PL["Waves"],PL["Tracked Time"],PL["Kills"],PL["Damage"]}
local function fields(run)
 local res,color=result(run)
 local own=run.squad and (run.squad[run.character]or run.squad[tostring(run.character)])
 local name=run.character_name or own and own.name or tostring(run.character or DASH)
 local damage=run.damage or own and own.damage
 return {History.timestamp(run.started_at),mission(run),name,
  class(run.class or own and own.class),difficulty(run),res,number(run.waves_completed),clock(run.tracked_seconds),
  number(run.kills),number(damage)},color
end
local function reset_scroll(view)if view.scroll then view.scroll.history=0 end end
local function button(view,cv,x,label,fn,disabled)
 return P.button(view,cv,x,D.top,120,34,label,fn,{dis=disabled})
end
local function select_run(view,path)
 view.io_mortis_run=path
 reset_scroll(view)
end
local function details(view,cv,run,back)
 button(view,cv,D.right-120,PL["Back"],back,false)
 view:_sheet(cv,D.sheet)
 if not run then
  view:_card(cv,D.left,D.sheet,D.width,64,PL["Could not read the Mortis run"])
  return view:_sheet_end(cv)
 end
 columns(view,cv,D.sheet,WIDTH,HEAD,true)
 local values,color=fields(run)
 columns(view,cv,D.sheet+32,WIDTH,values,false,color)
 cv:rect(D.left,D.sheet+64,D.width,1,C.frame,true)
 local y=D.sheet+75
 if run.summary_only then
  cv:text(PL["Only a summary was saved for this Mortis run."],D.left+8,y,900,29,15,C.muted)
  y=y+34
 end
 local list={}
 for id,row in pairs(run.squad or {})do
  if type(row)=="table"then list[#list+1]={id=tostring(id),row=row}end
 end
 table.sort(list,function(a,b)
  local own=tostring(run.character)
  if (a.id==own)~=(b.id==own)then return a.id==own end
  return a.id<b.id
 end)
 cv:text(PL["Squad members"],D.left+8,y,300,30,18,C.gold)
 y=y+34
 if #list==0 then cv:text(PL["No squad data was saved."],D.left+8,y,600,28,14,C.muted);y=y+30 end
 for _,entry in ipairs(list)do
  local row=entry.row
  local name=operative(row,entry.id)
  if row.left then name=name.." ("..PL["Left Mortis run"]..")"end
  cv:text(view:_fit(name,16,450),D.left+8,y,460,30,16,C.value)
  cv:text(class(row.class),D.left+476,y,215,30,15,C.muted)
  cv:text(PL["Kills"].." "..number(row.kills),D.left+712,y,185,30,15,C.value)
  cv:text(PL["Useful Damage"].." "..number(row.damage),D.left+895,y,277,30,15,C.value)
  local support=type(row.support)=="table"and row.support
  if support then
   local groups={{"Revives","revives"},{"Saves","saves"},{"Attacks Blocked","blocked"},{"Attacks Dodged","dodged"},
    {"Blitzes Used","blitzes"},{"Abilities Used","abilities"},{"Time In Coherency","coherency"}}
   local stats={}
   for _,metric in ipairs(groups)do
    local n=support[metric[2]]
    if type(n)=="number"then stats[#stats+1]=PL[metric[1]].." "..(metric[2]=="coherency"and clock(n)or number(n))end
   end
   if #stats>0 then
    for _,line in ipairs(P.wrap(view,table.concat(stats,"  /  "),14,D.width-36,D.font.medium))do
     y=y+23
     cv:text(line,D.left+8,y+7,D.width-24,24,14,C.muted)
    end
   end
  end
  y=y+32
  cv:rect(D.left,y,D.width,1,C.frame,true)
 end
 cv:rect(D.left,y+4,1,1,C.frame,true)
 view:_sheet_end(cv)
end
return function(view,cv,up)
 local archive=mod.io_mortis_history
 local path=view.io_mortis_run
 if not archive then
  view:_card(cv,D.left,D.sheet,D.width,64,PL["Mortis history is unavailable"])
  return
 end
 local cache=view.io_mortis_cache
 if not cache or cache.rev~=archive.revision then
  local ok,paths=pcall(archive.paths)
  if not ok then
   view:_card(cv,D.left,D.sheet,D.width,64,PL["Mortis history is unavailable"])
   return
  end
  cache={rev=archive.revision,paths=paths}
  view.io_mortis_cache=cache
 end
 if path then
  if cache.detail_path~=path then cache.detail_path,cache.detail=path,archive.detail(path)end
  view.io_crumbs={{PL["Match History"],up},{PL["Mortis Trials"],function()select_run(view,nil)end},{PL["Mortis run"]}}
  return details(view,cv,cache.detail,function()select_run(view,nil)end)
 end
 cache.detail_path,cache.detail=nil,nil
 local paths=cache.paths
 if #paths==0 then
  view:_card(cv,D.left,D.sheet,D.width,64,PL["No Mortis runs recorded"])
  return
 end
 local total=math.ceil(#paths/PAGE)
 local page=math.max(1,math.min(view.io_mortis_page or 1,total))
 local function move(n)view.io_mortis_page=n;reset_scroll(view)end
 button(view,cv,D.right-340,PL["Previous Page"],page>1 and function()move(page-1)end,page==1)
 cv:text(page.." / "..total,D.right-214,D.top,88,34,16,C.value,"center")
 button(view,cv,D.right-120,PL["Next Page"],page<total and function()move(page+1)end,page==total)
 if cache.page~=page then
  cache.page,cache.rows=page,{}
  for i=(page-1)*PAGE+1,math.min(page*PAGE,#paths)do
   cache.rows[#cache.rows+1]={path=paths[i],run=archive.row(paths[i])}
  end
 end
 view:_sheet(cv,D.sheet)
 columns(view,cv,D.sheet,WIDTH,HEAD,true)
 for i,item in ipairs(cache.rows)do
  local y=D.sheet+i*32
  cv:rect(D.left,y,D.width,1,C.frame,true)
  view:_hit("base",D.left,y,D.width,32,function()select_run(view,item.path)end,{bg=C.row_h})
  if item.run then
   local values,color=fields(item.run)
   columns(view,cv,y,WIDTH,values,false,color)
  else
   cv:text(PL["Could not read the Mortis run"],D.left+8,y,D.width-16,32,14,C.bad)
  end
 end
 view:_sheet_end(cv)
end
