"""Execute mock test via the system Lua 5.4 shared library."""
import sys
import ctypes as c
import ctypes.util
lib = ctypes.util.find_library("lua5.4")
if not lib:
    raise SystemExit("Install the system Lua 5.4 shared library or run lua5.4 tests/test_controller.lua")
lua = c.CDLL(lib)
lua.luaL_newstate.restype = c.c_void_p
lua.luaL_openlibs.argtypes = [c.c_void_p]
lua.luaL_loadfilex.argtypes = [c.c_void_p, c.c_char_p, c.c_char_p]
lua.lua_pcallk.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_longlong, c.c_void_p]
lua.lua_tolstring.argtypes = [c.c_void_p, c.c_int, c.c_void_p]
lua.lua_tolstring.restype = c.c_char_p
lua.lua_close.argtypes = [c.c_void_p]
state = lua.luaL_newstate()
assert state
try:
    lua.luaL_openlibs(state)
    result = lua.luaL_loadfilex(state, (sys.argv[1] if len(sys.argv)>1 else "tests/test_controller.lua").encode(), None)
    if result == 0:
        result = lua.lua_pcallk(state, 0, 0, 0, 0, None)
    if result:
        raise RuntimeError(lua.lua_tolstring(state, -1, None).decode())
finally:
    lua.lua_close(state)
