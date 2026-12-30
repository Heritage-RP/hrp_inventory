-- Fork checks: a drop made by a JavaScript resource has a real vector for its place, or nobody could open it
-- (CustomDrop, modules/inventory/server.lua).
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/custom_drop_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local file = assert(io.open('modules/inventory/server.lua', 'r'))
local source = file:read('a'):gsub('\r\n', '\n')
file:close()
local from = assert(source:find('local function CustomDrop(', 1, true))
local _, to = assert(source:find('\nend\n', from, true))

local vector = setmetatable({}, { __index = function(_, axis) return ({ x = 1.5, y = 2.5, z = 3.5 })[axis] end })
local sent

local env = setmetatable({
    generateInvId = function() return 'drop1' end,
    generateItems = function() return {}, 0 end,
    shared = { dropslots = 5, dropweight = 1000 },
    Inventory = { Drops = {}, Create = function() return {} end },
    TriggerClientEvent = function(_, _, _, drop) sent = drop end,
    vec3 = function(x, y, z) return { vector = true, x = x, y = y, z = z } end,
    type = function(value) return value == vector and 'vector3' or type(value) end,
}, { __index = _G })
local CustomDrop = assert(load(source:sub(from, to) .. '\nreturn CustomDrop', 'CustomDrop', 't', env))()

local function placed(coords)
    CustomDrop('Test', {}, coords)
    return sent.coords
end

check('a vector is kept', placed(vector) == vector)
for name, coords in pairs({ ['a list (JavaScript vector)'] = { 1.5, 2.5, 3.5 }, ['an object'] = { x = 1.5, y = 2.5, z = 3.5 } }) do
    local at = placed(coords)
    check(name .. ' becomes a vector', at.vector and at.x == 1.5 and at.y == 2.5 and at.z == 3.5)
end

os.exit(failures == 0 and 0 or 1)
