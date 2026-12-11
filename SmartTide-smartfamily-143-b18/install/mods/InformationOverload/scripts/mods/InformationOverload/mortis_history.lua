-- Completed Mortis runs use the existing packed values and atomic disk adapter.
-- Each file is also its chronological index entry. Its first line is the
-- compact list row and its second line is loaded only for details or recovery.
local mod=get_mod("information_overload")
local PL=mod.io_locale_pl
local H={}
local FOLDER="mortis-history/"
local MARKER=FOLDER.."legacy-v1.json"
local LEGACY="mortis_history_v1"

local function identity(v)
 return (type(v)=="string"and v~="" or type(v)=="number")and tostring(v)or nil
end
function H.same_run(a,b)
 if identity(a.character)~=identity(b.character)or not identity(a.character)then return false end
 local instance,session=identity(a.mission_instance),identity(a.native_session_id)
 return (instance~=nil and instance==identity(b.mission_instance))
  or (session~=nil and session==identity(b.native_session_id))
end
local function token(kind,id,character)
 if not identity(id) or not identity(character)then return "0"end
 local value=kind..tostring(id).."\0"..tostring(character)
 local hash=0
 for i=1,#value do hash=(hash*65599+value:byte(i))%4294967296 end
 return string.format("%010.0f",hash)
end
local function tokens(run)
 return token("m",run.mission_instance,run.character),token("s",run.native_session_id,run.character)
end
local function is_run(path)
 return type(path)=="string"and path:match("^mortis%-history/[LN]%-%d+%-%d+_%d+_%d+_%.jsonl$")~=nil
end
local function summarize(run)
 local row={}
 for _,field in ipairs({"mission_name","mission_display_name","arena","mission_instance","native_session_id","native_mode",
  "character","character_name","class","started_at","difficulty","patch","result","waves_completed","tracked_seconds",
  "full","kills","damage","summary_only"})do row[field]=run[field]end
 local own=run.squad and (run.squad[run.character]or run.squad[tostring(run.character)])
 if type(own)=="table"then
  row.character_name=row.character_name or own.name
  row.class=row.class or own.class
  row.damage=row.damage or own.damage
 end
 return row
end

function H.new(store,notice)
 local A={revision=0}
 local adapter=store.a
 local queue,legacy,recovery={},nil,nil
 local first,last,retry=1,0,0
 local initialized,reported
 local function changed()A.revision=A.revision+1 end
 local function read_row(path)
  local bytes=adapter.read(path,"*l")
  if not bytes then return nil end
  local row=store:decode(bytes)
  return type(row)=="table"and row.schema==2 and row.run or nil
 end
 local function payload(bytes)
  local header,body=bytes:match("^([^\n]+)\n(.+)$")
  if not header then return nil end
  local row,run=store:decode(header),store:decode(body)
  if type(row)=="table"and row.schema==2 and type(run)=="table"
   and store.equal(row.run,summarize(run))then return run end
 end
 local function same_on_disk(path,run)
  local ok,old=pcall(function()
   local bytes=adapter.read(path)
   return bytes and payload(bytes)
  end)
  return ok and old and store.equal(old,run)
 end
 local function write(path,run)
  if adapter.exists(path)then
   assert(same_on_disk(path,run),PL["Mortis history filename collision"])
   return
  end
  local bytes=store:encode({schema=2,run=summarize(run)}).."\n"..store:encode(run)
  assert(adapter.atomic(path,bytes),PL["Could not save Mortis history"])
  changed()
 end
 local function recorded(run)
  local instance,session=tokens(run)
  local function matches(t)
   if t=="0"then return false end
   for _,path in ipairs(adapter.mortis_files("*_"..t.."_*.jsonl"))do
    if is_run(path)then
     local ok,old=pcall(read_row,path)
     if ok and old and H.same_run(run,old)then return true end
    end
   end
   return false
  end
  if legacy then
   for _,old in ipairs(legacy.runs)do
    if type(old)=="table"and H.same_run(run,old)then return true end
   end
  end
  return matches(instance)or (session~=instance and matches(session))
 end
 local function recover(path)
  local final=path:sub(1,-5)
  if not is_run(final)or adapter.exists(final)then return end
  local bytes=adapter.read(path)
  if not bytes then return end
  local ok,run=pcall(payload,bytes)
  if ok and run then
   assert(adapter.commit(final,bytes),PL["Could not save Mortis history"])
   changed()
  else
   notice(PL["An incomplete Mortis save was kept for recovery."])
  end
 end
 local function open()
  assert(adapter and adapter.mortis_files,PL["File storage is unavailable"])
  local files=adapter.mortis_files("*.jsonl.tmp")
  local entry=store.manifest.entries[LEGACY]
  local source=entry and entry.file
  local marker
  if source then
   local ok,value=pcall(store.read,store,MARKER)
   if ok and type(value)=="table"then marker=value end
   if not marker or marker.source~=source then
    local readable,old=pcall(store.read,store,source)
    if readable and type(old)=="table"and old.schema==1 and type(old.runs)=="table"then
     legacy={source=source,runs=old.runs,next=1}
    else
     notice(PL["Could not read the previous Mortis history"])
    end
   end
  end
  recovery=files
  initialized=true
  changed()
 end
 local function migrate()
  local pos=legacy.next
  local old=legacy.runs[pos]
  if old==nil then
   assert(adapter.atomic(MARKER,store:encode({schema=2,source=legacy.source,count=pos-1})),
    PL["Could not save Mortis history"])
   legacy=nil
   changed()
   return
  end
  assert(type(old)=="table",PL["Could not read the previous Mortis history"])
  local record={}
  for k,v in pairs(old)do record[k]=v end
  record.summary_only=true
  local instance,session=tokens(record)
  local order=1000000000000-pos
  local path=FOLDER..string.format("L-%012.0f-0_%s_%s_.jsonl",order,instance,session)
  -- The source array is newest first. Keep its exact order and every entry.
  write(path,record)
  legacy.next=pos+1
 end
 local function save_next()
  local entry=queue[first]
  if not entry then return end
  local run=entry.run
  if not recorded(run)then
   if entry.path==nil then
    local instance,session=tokens(run)
    local prefix=FOLDER.."N-"..entry.stamp.."-"
    local suffix="_"..instance.."_"..session.."_.jsonl"
    local n=0
    for _,path in ipairs(adapter.mortis_files("N-"..entry.stamp.."-*.jsonl*"))do
     local order=tonumber(path:sub(#prefix+1):match("^(%d+)_"))
     if order then n=math.max(n,order)end
    end
    entry.path=prefix..string.format("%08d",n+1)..suffix
   end
   write(entry.path,run)
  end
  queue[first]=nil
  first=first+1
  if first>last then first,last=1,0 end
 end
 local function work()
  if not initialized then open();return true end
  if recovery then
   local path=recovery[#recovery]
   if path then recover(path);recovery[#recovery]=nil;return true end
   recovery=nil
  end
  if first<=last then save_next();return true end
  if legacy then migrate();return true end
  return false
 end
 function A.step(now,force)
  if not adapter or initialized and not recovery and not legacy and first>last
   or not force and now<retry then return false end
  local ok,more=pcall(work)
  if ok then reported=nil;return more end
  retry=now+15
  if not reported then
   reported=true
   notice(PL["Mortis history could not be updated: %s"]:format(tostring(more)))
  end
  return false
 end
 function A.add(run)
  if not adapter then notice(PL["Could not save Mortis history"]);return end
  last=last+1
  queue[last]={run=run,stamp=string.format("%014.0f",os.time())}
  A.step(os.clock(),true)
 end
 function A.flush()
  -- Active Mod Framework unload can end between sliced migration steps.
  -- Leave migration resumable and drain finished runs when there are any.
  while first<=last and A.step(os.clock(),true)do end
 end
 function A.paths()
  local out={}
  if not initialized then return out end
  for _,path in ipairs(adapter.mortis_files("*.jsonl"))do if is_run(path)then out[#out+1]=path end end
  table.sort(out,function(a,b)return a>b end)
  return out
 end
 function A.row(path)
  if not is_run(path)then return nil end
  local ok,row=pcall(read_row,path)
  return ok and row or nil
 end
 function A.detail(path)
  if not is_run(path)then return nil end
  local ok,run=pcall(function()
   local bytes=adapter.read(path)
   return bytes and payload(bytes)
  end)
  return ok and run or nil
 end
 return A
end
return H
