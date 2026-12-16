-- Only load source-backed helpers that the harness has established are needed.
-- No changes are made to the installed modpack.
local nr=...
local function source(path)
 local f=assert(io.open(nr..'/'..path,'rb'))
 local s=f:read('*a'); f:close()
 return (s:gsub('^\239\187\191',''))
end
local path='scripts/foundation/utilities/table.lua'
local body=assert(source(path):match('(table%.is_empty%s*=%s*function.-\nend)'), 'native table.is_empty missing')
assert(load('local table,next=table,next\n'..body,'@'..path,'t',_G))()
local H={native_is_empty=table.is_empty, audit={}, enabled=os.getenv('SF_NATIVE_AUDIT')=='1'}
assert(table.is_empty({}) and not table.is_empty({x=false}))
function H.reset_audit() H.audit={} end
function H.emit_audit(case)
 if not H.enabled then return end
 local names={}; for k in pairs(H.audit) do names[#names+1]=k end; table.sort(names)
 for _,name in ipairs(names) do
  local v=H.audit[name]; local reasons={}
  for reason,count in pairs(v.reasons) do reasons[#reasons+1]=reason:gsub('[\r\n|]',' ')..' x'..count end
  table.sort(reasons)
  print('NATIVE_AUDIT|'..case..'|'..name..'|'..v.calls..'|'..v.errors..'|'..table.concat(reasons,' / '))
 end
end
function H.wrap(t,key,prefix)
 if not H.enabled then return end
 local original=assert(t[key]); local name=prefix..'.'..key
 t[key]=function(...)
  local v=H.audit[name]
  if not v then v={calls=0,errors=0,reasons={}}; H.audit[name]=v end
  v.calls=v.calls+1
  local r=table.pack(pcall(original,...))
  if not r[1] then
   v.errors=v.errors+1; local reason=tostring(r[2]);v.reasons[reason]=(v.reasons[reason] or 0)+1
   error(r[2],0)
  end
  return table.unpack(r,2,r.n)
 end
end
_G.SF143_HARNESS=H
return H
