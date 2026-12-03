from pathlib import Path
import ctypes as c
l=c.CDLL('liblua5.4.so.0'); l.luaL_newstate.restype=c.c_void_p; L=l.luaL_newstate(); l.luaL_openlibs.argtypes=[c.c_void_p]; l.luaL_openlibs(L); l.luaL_loadstring.argtypes=[c.c_void_p,c.c_char_p]; l.lua_pcallk.argtypes=[c.c_void_p,c.c_int,c.c_int,c.c_int,c.c_longlong,c.c_void_p]; l.lua_tolstring.argtypes=[c.c_void_p,c.c_int,c.c_void_p]; l.lua_tolstring.restype=c.c_char_p
s='SlashCmdList={}; function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end\n'+Path(__file__).with_name('Core.lua').read_text()+'\nlocal report=soloTests(); print(report); assert(not report:find("FAIL"))'; r=l.luaL_loadstring(L,s.encode()) or l.lua_pcallk(L,0,0,0,0,None)
if r: raise RuntimeError(l.lua_tolstring(L,-1,None))
