--[[
Inventories already in memory (Heritage-RP).

`Inventory(id)` loads what is not in memory. For the trunk of a vehicle it asks the vehicle's client for the model and
waits: an inventory that is only being forgotten must not go through it, the vehicle may be deleted meanwhile.

No FiveM call here: the caller passes the table of inventories.
]]

local Loaded = {}

--- @param inventories table<any, table> every inventory in memory, by id
--- @param inv any an inventory, its id, or `{ id, owner }`
--- @param trimplate? boolean the plates of the trunks and gloveboxes are kept without their spaces
--- @return table? inventory nil when it is not in memory
function Loaded.find(inventories, inv, trimplate)
    local owner

    if type(inv) == 'table' then
        if inv.__index then return inv end
        inv, owner = inv.id, inv.owner
    end

    if inv == nil then return end

    if trimplate and type(inv) == 'string' then
        local kind, plate = inv:match('^(trunk)(.*)$')
        if not kind then kind, plate = inv:match('^(glove)(.*)$') end
        if kind then inv = kind .. plate:match('^%s*(.-)%s*$') end
    end

    return owner and inventories[('%s:%s'):format(inv, owner)] or inventories[inv]
end

return Loaded
