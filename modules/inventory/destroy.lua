-- fork patch (PRODUCTION-SERVER#708): what a player destroys of one of their own stacks (pure, tests/lua/destroy_spec.lua)
local Destroy = {}

---How many items of the stack go: `count` of them, the whole stack for 0 or more than it holds. Nil when refused.
---@param slotData { name: string, count: number, metadata?: table }?
---@param name any the item the player saw in the slot: it may have moved since
---@param count any
---@param openContainer any id of the container the player has open
function Destroy.count(slotData, name, count, openContainer)
	if not slotData or slotData.name ~= name then return end
	if math.type(count) ~= 'integer' or count < 0 then return end

	local container = slotData.metadata and slotData.metadata.container
	if container and container == openContainer then return end

	return (count == 0 or count > slotData.count) and slotData.count or count
end

return Destroy
