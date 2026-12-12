-- Fork checks: forgetting a trunk never loads it, and a vehicle deleted while its trunk loads is no script error
-- (modules/inventory/loaded.lua, modules/inventory/server.lua).
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/remove_inventory_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local file = assert(io.open('modules/inventory/server.lua', 'r'))
local source = file:read('a'):gsub('\r\n', '\n')
file:close()

--- The text of a top-level function of server.lua, in plain Lua (`?.` only exists in the FiveM one).
local function functionText(head)
    local from = assert(source:find(head, 1, true), head .. ' not found')
    local _, to = assert(source:find('\nend\n', from, true))
    return (source:sub(from, to):gsub('%?%.', '.'))
end

local VEHICLE, PLATE = 135425, 'DIRSCKDE'

--- server.lua's own loader and Inventory.Remove, over a world of one vehicle. `whileWaiting` runs while its client is
--- asked for the model and class, as another script does when the coroutine yields.
local function world(whileWaiting)
    local w = { asked = 0, created = 0, saved = 0, exists = true, inventories = {} }

    local function entity(handle)
        if not w.exists then error('Tried to access invalid entity: ' .. handle) end
        return handle
    end

    local env = setmetatable({
        source = nil,
        Inventories = w.inventories,
        Inventory = {},
        Loaded = (function()
            local loaded = io.open('modules/inventory/loaded.lua', 'r')
            if not loaded then return end
            loaded:close()
            return dofile('modules/inventory/loaded.lua')
        end)(),
        RegisteredStashes = {},
        Vehicles = { trunk = {}, glovebox = {} },
        VehicleStorage = { size = function() return { 20, 50000 } end },
        activeIdentifiers = {},
        server = { getOwnedVehicleId = function(handle) entity(handle) return 8 end },
        shared = { info = function() end },
        lib = { callback = { await = function()
            w.asked = w.asked + 1
            if whileWaiting then whileWaiting(w) end
            return 'model', 1
        end } },
        GetAllVehicles = function() return w.exists and { VEHICLE } or {} end,
        GetVehicleNumberPlateText = function(handle) entity(handle) return PLATE end,
        NetworkGetNetworkIdFromEntity = function(handle) entity(handle) return 4353 end,
        NetworkGetEntityFromNetworkId = function() return w.exists and VEHICLE or 0 end,
        NetworkGetEntityOwner = function(handle) entity(handle) return 1 end,
        DoesEntityExist = function() return w.exists end,
    }, { __index = _G })

    local Inventory = env.Inventory
    function Inventory.Create(id)
        w.created = w.created + 1
        w.inventories[id] = { __index = true, id = id, openedBy = {}, changed = false }
        return w.inventories[id]
    end
    function Inventory.Save() w.saved = w.saved + 1 end

    assert(load(functionText('local function loadInventoryData(') .. 'load_ = loadInventoryData\n'
        .. functionText('function Inventory.Remove('), '@server.lua', 't', env))()

    setmetatable(Inventory, { __call = function(_, inv)
        if type(inv) == 'table' then return inv.__index and inv or env.load_(inv) end
        return w.inventories[inv] or env.load_({ id = inv })
    end })

    w.Inventory, w.load = Inventory, env.load_
    return w
end

local deleted = function(w) w.exists = false end

-- The staff deletes a claimed vehicle: its trunk and glovebox are forgotten, then the vehicle goes.
do
    local w = world(deleted)
    local trunk, err = pcall(w.Inventory.Remove, 'trunk' .. PLATE)
    check('forgetting a trunk nobody opened is no error', trunk or not io.write('     ', tostring(err), '\n'))
    check('forgetting a trunk nobody opened asks no client', w.asked == 0)
    check('forgetting a trunk nobody opened loads nothing', w.created == 0)
end

do
    local w = world()
    local trunk = w.Inventory.Create('trunk' .. PLATE)
    trunk.changed = true
    w.Inventory.Remove('trunk' .. PLATE)
    check('a trunk in memory is saved then forgotten', w.saved == 1 and w.inventories['trunk' .. PLATE] == nil)
    w.Inventory.Remove(w.Inventory.Create('glove' .. PLATE))
    check('an inventory object is forgotten', w.inventories['glove' .. PLATE] == nil)
    check('nothing to forget without an id', pcall(w.Inventory.Remove, nil))
    w.Inventory.Create('trunk' .. PLATE)
    w.Inventory.Lock = true
    w.Inventory.Remove('trunk' .. PLATE)
    check('nothing is forgotten while the inventories are locked', w.inventories['trunk' .. PLATE] ~= nil)
end

-- A player opens a trunk, and the vehicle goes while their client answers.
do
    local w = world(deleted)
    local ok, result = pcall(w.load, { id = 'trunk' .. PLATE, netid = 4353 })
    check('a vehicle deleted while its trunk loads is no error', ok or not io.write('     ', tostring(result), '\n'))
    check('its trunk is not opened', ok and not result and w.created == 0)
end

do
    local w = world()
    w.exists = false
    local ok, result = pcall(w.load, { id = 'trunk' .. PLATE, netid = 4353 })
    check('a vehicle already gone is no error', ok or not io.write('     ', tostring(result), '\n'))
    check('its client is not asked', ok and not result and w.asked == 0)
end

do
    local w = world()
    local trunk = w.load({ id = 'trunk' .. PLATE, netid = 4353 })
    check('the trunk of a vehicle that stays is loaded', trunk and trunk.entityId == VEHICLE and trunk.netid == 4353)
end

local ok, Loaded = pcall(dofile, 'modules/inventory/loaded.lua')
check('modules/inventory/loaded.lua exists', ok)
if ok then
    local trunk, own, shared = { id = 'trunkAB 12' }, { id = 'bank:7' }, { id = 'locker' }
    local all = { ['trunkAB 12'] = trunk, ['bank:7'] = own, locker = shared, [3] = { id = 3 } }
    check('by id', Loaded.find(all, 'locker') == shared and Loaded.find(all, 3) == all[3])
    check('by table', Loaded.find(all, { id = 'locker' }) == shared)
    check('a personal stash, by owner', Loaded.find(all, { id = 'bank', owner = 7 }) == own)
    check('a shared stash asked with an owner', Loaded.find(all, { id = 'locker', owner = 7 }) == shared)
    check('a plate with spaces, when the server trims them', Loaded.find(all, 'trunkAB 12  ', true) == trunk)
    check('a plate with spaces is kept otherwise', Loaded.find(all, 'trunkAB 12  ') == nil)
    check('not in memory', Loaded.find(all, 'gloveAB 12') == nil and Loaded.find(all, nil) == nil
        and Loaded.find(all, {}) == nil)
end

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
