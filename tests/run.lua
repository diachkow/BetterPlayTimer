-- Runs unit tests with luaunit. Usage: luajit tests/run.lua <test file>...
-- `mise run test` passes every tests/**/*_test.lua file.
--
-- Each test file returns a table of test functions whose names start with `test_`.
-- The runner registers it under `Test<FileName>` so luaunit can find it without the
-- test files having to create globals.

package.path = "tests/support/?.lua;" .. package.path

local lu = require("luaunit")

for _, path in ipairs(arg) do
	---@type table<string, fun()>
	local suite = dofile(path)
	assert(type(suite) == "table", path .. " must return a table of test functions")
	local name = path:match("([^/\\]+)_test%.lua$")
	assert(name, path .. " must be named <Name>_test.lua")
	rawset(_G, "Test" .. name, suite)
end

os.exit(lu.LuaUnit.run("--verbose"))
