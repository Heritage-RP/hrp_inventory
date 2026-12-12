local function useExport(resource, export)
	return function(...)
		return exports[resource][export](nil, ...)
	end
end

local ItemList = {}
local isServer = IsDuplicityVersion()

local function setImagePath(path)
    if path then
        return path:match('^[%w]+://') and path or ('%s/%s'):format(client.imagepath, path)
    end
end

---@param data OxItem
local function newItem(data)
	data.weight = data.weight or 0

	if data.close == nil then
		data.close = true
	end

	if data.stack == nil then
		data.stack = true
	end

	local clientData, serverData = data.client, data.server
	---@cast clientData -nil
	---@cast serverData -nil

	if not data.consume and (clientData and (clientData.status or clientData.usetime or clientData.export) or serverData?.export) then
		data.consume = 1
	end

	if isServer then
        ---@cast data OxServerItem
        serverData = data.server
		data.client = nil

		if not data.durability then
			if data.degrade or (data.consume and data.consume ~= 0 and data.consume < 1) then
				data.durability = true
			end
		end

        if not serverData then goto continue end

        if serverData.export then
            data.cb = useExport(string.strsplit('.', serverData.export))
        end
	else
        ---@cast data OxClientItem
        clientData = data.client
		data.server = nil
		data.count = 0

        if not clientData then goto continue end

        if clientData.export then
            data.export = useExport(string.strsplit('.', clientData.export))
        end

        clientData.image = setImagePath(clientData.image)

        if clientData.propTwo then
            clientData.prop = clientData.prop and { clientData.prop, clientData.propTwo } or clientData.propTwo
            clientData.propTwo = nil
        end
	end

    ::continue::
	ItemList[data.name] = data
end

-- Labels in the server's language (modules/items/labels.lua): `items.<name>` (`item_descriptions.<name>`) of the
-- locales before the label (description) written with the item, for the items of this resource and the declared ones.
local Labels = require 'modules.items.labels'
local ownLabels = lib.getLocales()

---A weapon, an ammunition, a component or a tint: a list of data/weapons.lua, or the one another resource declares.
---@param type 'Weapons' | 'Ammo' | 'Components' | 'Tints'
---@param k string
---@param v table
local function newWeapon(type, k, v)
	v.name = k
	v.close = type == 'Ammo' and true or false
	v.weight = v.weight or 0

	if type == 'Weapons' then
		---@cast v OxWeapon
		v.model = v.model or k -- actually weapon type or such? model for compatibility
		v.hash = joaat(v.model)
		v.stack = v.throwable and true or false
		v.durability = v.durability or 0.05
		v.weapon = true
	else
		v.stack = true
	end

	v[type == 'Ammo' and 'ammo' or type == 'Components' and 'component' or type == 'Tints' and 'tint' or 'weapon'] = true

	if isServer then v.client = nil else
		v.count = 0
		v.server = nil
		local clientData = v.client

		if clientData?.image then
			clientData.image = setImagePath(clientData.image)
		end
	end

	ItemList[k] = v
end

for type, data in pairs(lib.load('data.weapons') or {}) do
	for k, v in pairs(data) do
		Labels.apply(ownLabels, k, v)
		newWeapon(type, k, v)
	end
end

for k, v in pairs(lib.load('data.items') or {}) do
	v.name = k
	Labels.apply(ownLabels, k, v)
	local success, response = pcall(newItem, v)

    if not success then
        warn(('An error occurred while creating item "%s" callback!\n^1SCRIPT ERROR: %s^0'):format(k, response))
    end
end

ItemList.cash = ItemList.money

-- Items declared by other resources (Heritage-RP, PRODUCTION-SERVER#464): see modules/items/declared.lua.
local Declared = require 'modules.items.declared'
local declaredBy = {} ---@type table<string, string> item name → declaring resource
local declaredEnv = { vec3 = vec3, joaat = joaat, exports = exports }

local function reportDeclared(level, message, attrs)
    if HrpLog then return HrpLog[level](message, attrs) end
    if level ~= 'info' then warn(('%s: %s'):format(message, json.encode(attrs))) end
end

--- The item labels and descriptions of a resource's own locales, in the language of this side.
---@param resource string
local function declaredLabels(resource)
    local decoded = {}

    for i, file in ipairs(Labels.files(lib.getLocaleKey())) do
        local raw = LoadResourceFile(resource, file)
        local ok, data = false, nil

        if raw then ok, data = pcall(json.decode, raw) end
        decoded[i] = ok and data or nil
    end

    return Labels.dictionary(decoded[1], decoded[2])
end

---@param resource string
local function loadDeclared(resource)
    local files = GetNumResourceMetadata(resource, Declared.METADATA)
    local labels

    for i = 0, (files or 0) - 1 do
        local file = GetResourceMetadata(resource, Declared.METADATA, i)
        local raw = file and LoadResourceFile(resource, file)
        local ok, decoded = false, nil

        if raw then ok, decoded = pcall(json.decode, raw) end

        if not ok then
            reportDeclared('error', 'declared items refused', {
                resource = resource, file = file, problem = raw and 'invalid JSON' or 'file not found (fxmanifest files?)',
            })
        else
            local items, problems = Declared.convert(resource, decoded, declaredEnv)
            local weapons, ammo, armProblems = Declared.arms(resource, decoded, function(name)
                return ItemList[name] ~= nil and ItemList[name].ammo == true
            end)
            local count = 0

            table.move(armProblems, 1, #armProblems, #problems + 1, problems)

            local function add(list, create)
                for name, data in pairs(list) do
                    local allowed, reason = Declared.claim(declaredBy, ItemList[name] ~= nil, resource, name)

                    if not allowed then
                        problems[#problems + 1] = reason
                    else
                        local previous = ItemList[name]
                        data.name = name
                        labels = labels or declaredLabels(resource)
                        Labels.apply(labels, name, data)
                        local success, response = pcall(create, name, data)

                        if not success then
                            problems[#problems + 1] = ('%s: item "%s": %s'):format(resource, name, response)
                        else
                            declaredBy[name] = resource
                            count += 1
                            -- the client counts what the player carries: a restarted resource must not reset it
                            if previous and not isServer then ItemList[name].count = previous.count end
                        end
                    end
                end
            end

            add(items, function(_, data) newItem(data) end)
            add(ammo, function(name, data) newWeapon('Ammo', name, data) end)
            add(weapons, function(name, data) newWeapon('Weapons', name, data) end)

            for _, problem in ipairs(problems) do
                reportDeclared('error', 'declared item refused', { resource = resource, file = file, problem = problem })
            end

            reportDeclared('info', 'declared items loaded', { resource = resource, file = file, items = count })
        end
    end
end

-- The server reads every resource it knows, started or not: the items exist before their resource starts and stay
-- while it is stopped, so no inventory loses them. The client only reads the resources it runs (their files).
for i = 0, GetNumResources() - 1 do
    local resource = GetResourceByFindIndex(i)

    if resource and resource ~= cache.resource and (isServer or GetResourceState(resource) == 'started') then
        loadDeclared(resource)
    end
end

-- A resource (re)started later reloads its file: same items replaced, new ones added.
AddEventHandler(isServer and 'onResourceStart' or 'onClientResourceStart', function(resource)
    if resource ~= cache.resource then loadDeclared(resource) end
end)

return ItemList
