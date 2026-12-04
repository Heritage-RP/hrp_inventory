-- fork patch (PRODUCTION-SERVER#894): size of a vehicle's trunk or glovebox (pure, tests/lua/vehicle_storage_spec.lua)
local Storage = {}

---@param sizes table sizes of data/vehicles.lua for this kind of storage: `models[<hash>]`, then `[<class>]`
---@param model? number nil when the client that was asked is gone
---@param class? number
---@return table? size { slots, weight }, nil when the vehicle has no such storage (a bicycle, the trunk of a boat)
function Storage.size(sizes, model, class)
    return model and sizes.models[model] or class and sizes[class] or nil
end

return Storage
