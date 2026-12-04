-- Fork checks (PRODUCTION-SERVER#708): destroying an item of one's own inventory, modules/inventory/destroy.lua.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/destroy_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local Destroy = dofile('modules/inventory/destroy.lua')
local water = { name = 'water', count = 5, metadata = {} }
local bag = { name = 'backpack', count = 1, metadata = { container = 'bag-1' } }

check('the amount asked for', Destroy.count(water, 'water', 2) == 2)
check('0 is the whole stack', Destroy.count(water, 'water', 0) == 5)
check('never more than the stack', Destroy.count(water, 'water', 99) == 5)
check('an empty slot', Destroy.count(nil, 'water', 1) == nil)
check('another item took the slot', Destroy.count(water, 'bandage', 1) == nil)
check('not an amount', Destroy.count(water, 'water', -1) == nil and Destroy.count(water, 'water', 1.5) == nil
    and Destroy.count(water, 'water', '2') == nil and Destroy.count(water, 'water', nil) == nil)
check('an open bag stays', Destroy.count(bag, 'backpack', 0, 'bag-1') == nil)
check('a closed bag goes', Destroy.count(bag, 'backpack', 0, 'bag-2') == 1)

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
