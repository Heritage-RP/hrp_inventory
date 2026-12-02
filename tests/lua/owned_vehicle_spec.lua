-- Fork checks (PRODUCTION-SERVER#894): trunks of owned vehicles kept by another resource, modules/vehicles/owned.lua.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/owned_vehicle_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local Owned = dofile('modules/vehicles/owned.lua')

check('the state bag is ownedVehicleId', Owned.STATE == 'ownedVehicleId')
check("the framework's own vehicle wins", Owned.id(12, 40) == 12)
check('a row id set by another resource is used', Owned.id(nil, 40) == 40)
check('a row id read as a float is an integer', math.type(Owned.id(nil, 40.0)) == 'integer')
check('no vehicle id without either', Owned.id(nil, nil) == nil)
check('not a row id', Owned.id(nil, 0) == nil and Owned.id(nil, -3) == nil and Owned.id(nil, 2.5) == nil
    and Owned.id(nil, '7') == nil and Owned.id(nil, true) == nil)

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
