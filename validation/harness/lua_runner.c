#include <stdio.h>
#include <stdlib.h>
#include <stddef.h>
typedef struct lua_State lua_State;
typedef long long lua_Integer;
typedef long long lua_KContext;
typedef int (*lua_KFunction)(lua_State*,int,lua_KContext);
extern lua_State *luaL_newstate(void);
extern void luaL_openlibs(lua_State*);
extern void lua_close(lua_State*);
extern int luaL_loadfilex(lua_State*,const char*,const char*);
extern int lua_pcallk(lua_State*,int,int,int,lua_KContext,lua_KFunction);
extern const char *lua_tolstring(lua_State*,int,size_t*);
extern void lua_createtable(lua_State*,int,int);
extern const char *lua_pushstring(lua_State*,const char*);
extern void lua_rawseti(lua_State*,int,lua_Integer);
extern void lua_setglobal(lua_State*,const char*);
int main(int argc,char **argv){
 if(argc<2){fprintf(stderr,"Usage: lua_runner script [args...]\n");return 2;}
 lua_State *L=luaL_newstate();if(!L)return 2;luaL_openlibs(L);
 lua_createtable(L,argc-2,0);for(int i=2;i<argc;i++){lua_pushstring(L,argv[i]);lua_rawseti(L,-2,i-1);}lua_setglobal(L,"arg");
 int rc=luaL_loadfilex(L,argv[1],NULL);if(!rc)rc=lua_pcallk(L,0,0,0,0,NULL);
 if(rc){const char *err=lua_tolstring(L,-1,NULL);fprintf(stderr,"LUA_ERROR %s\n",err?err:"(nonstring error)");}
 lua_close(L);return rc?1:0;
}
