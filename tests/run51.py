import sys, lupa.lua51 as l51
L = l51.LuaRuntime(unpack_returned_tuples=True)
script, d, n = sys.argv[1], sys.argv[2], sys.argv[3]
f = L.eval('function(s,d,n) local c = assert(loadfile(s)); return c(d,n) end')
f(script, d, n)
