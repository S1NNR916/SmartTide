import ctypes as C,sys
from pathlib import Path
lib=C.CDLL('liblua5.4.so.0');P=C.c_void_p
lib.luaL_newstate.restype=P
lib.luaL_openlibs.argtypes=[P]
lib.luaL_loadfilex.argtypes=[P,C.c_char_p,C.c_char_p];lib.luaL_loadfilex.restype=C.c_int
lib.lua_pcallk.argtypes=[P,C.c_int,C.c_int,C.c_int,C.c_longlong,P];lib.lua_pcallk.restype=C.c_int
lib.lua_tolstring.argtypes=[P,C.c_int,C.POINTER(C.c_size_t)];lib.lua_tolstring.restype=C.c_char_p
lib.lua_settop.argtypes=[P,C.c_int];lib.lua_close.argtypes=[P]
lib.luaL_loadstring.argtypes=[P,C.c_char_p];lib.luaL_loadstring.restype=C.c_int
L=lib.luaL_newstate();lib.luaL_openlibs(L)
def err():
 b=lib.lua_tolstring(L,-1,None);return b.decode(errors='replace') if b else '(nonstring error)'
if sys.argv[1]=='compile':
 root=Path(sys.argv[2]); files=sorted(root.rglob('*.lua')); errors=[]
 for f in files:
  if lib.luaL_loadfilex(L,str(f).encode(),None):errors.append((str(f.relative_to(root)),err()))
  lib.lua_settop(L,0)
 print('COMPILE',len(files),'ERRORS',len(errors))
 for e in errors:print(*e,sep='|')
 lib.lua_close(L);sys.exit(bool(errors))
else:
 import json
 cmd='arg={'+','.join(json.dumps(a) for a in sys.argv[3:])+'}'
 if lib.luaL_loadstring(L,cmd.encode()) or lib.lua_pcallk(L,0,0,0,0,None):raise RuntimeError(err())
 if lib.luaL_loadfilex(L,sys.argv[2].encode(),None) or lib.lua_pcallk(L,0,0,0,0,None):
  print('LUA_ERROR',err(),file=sys.stderr);sys.exit(1)
 lib.lua_close(L)
