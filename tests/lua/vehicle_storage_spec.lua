-- Fork checks (PRODUCTION-SERVER#894): a vehicle without a trunk or a glovebox, modules/vehicles/storage.lua.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/vehicle_storage_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local Storage = dofile('modules/vehicles/storage.lua')
local sizes = { [1] = { 41, 328000 }, models = { [99] = { 11, 10000 } } }

check('the size of the class', Storage.size(sizes, 5, 1)[1] == 41)
check('the size of the model first', Storage.size(sizes, 99, 1)[1] == 11)
check('a bicycle has none', Storage.size(sizes, 5, 13) == nil)
check('no answer from the client', Storage.size(sizes, nil, nil) == nil)

-- the server uses the rule, and stops before it reads the size
local file = assert(io.open('modules/inventory/server.lua')); local code = file:read('a'); file:close()
check('no inventory is created without a size', code:find('if not storage then return false end', 1, true) ~= nil)

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
