--[[
Owned vehicles kept by another resource (Heritage-RP, PRODUCTION-SERVER#894).

A trunk or glovebox is saved in the framework's vehicles table under the vehicle's id. With ox_core, that id comes
from ox_core's own vehicle object, which only exists for the base models it spawns. A resource that keeps rows of
that table itself (addon models: hrp-vehicles) sets the entity state bag `ownedVehicleId` to the row's id: its trunk
and glovebox are then saved and loaded under that id too. The framework's own vehicle wins.

No FiveM call here: the bridge passes both values.
]]

local Owned = {}

--- Entity state bag naming the row of the vehicles table (an integer above 0).
Owned.STATE = 'ownedVehicleId'

--- @param frameworkId? number|string the id of the framework's own vehicle object, if any
--- @param stateId? any the entity's `ownedVehicleId` state bag
--- @return number|string|nil
function Owned.id(frameworkId, stateId)
    if frameworkId ~= nil then return frameworkId end
    if type(stateId) == 'number' and stateId > 0 and stateId == math.floor(stateId) then
        return math.tointeger(stateId) or stateId
    end
    return nil
end

return Owned
