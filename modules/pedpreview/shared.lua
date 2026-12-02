-- Character preview (fork patch, Heritage-RP/PRODUCTION-SERVER#928): the player's real ped in the middle of the
-- inventory, drawn by the game itself. When the inventory opens, modules/pedpreview/client.lua opens an empty frontend
-- menu (no background) and gives it a local clone of the player's ped (`GivePedToPauseMenu`, as the pause menu does);
-- the page leaves the middle of its worn panel see-through. One fixed view: no button to turn or zoom. A resource that
-- changes the ped's look while the inventory is open (clothing) asks for a new clone with `refreshPedPreview`.
--
-- Convars (replicated, `setr`): `inventory:pedpreview` (1 by default, 0 keeps the silhouette) and `inventory:pedx`, the
-- horizontal place of the ped on screen (fraction of the width, 0.5 by default) where the page centres the worn panel,
-- and `inventory:pedlight` (0 by default), the pause menu's light on the ped: it made the ped stand out over the
-- inventory (PRODUCTION-SERVER#954). Read at each give: `setr inventory:pedlight 1` then a new clone shows it.
-- These rules are pure: tests/lua/pedpreview_spec.lua checks them.

local PedPreview = {}

PedPreview.CONVAR = 'inventory:pedpreview'
PedPreview.CONVAR_X = 'inventory:pedx'
PedPreview.CONVAR_LIGHT = 'inventory:pedlight'
PedPreview.MENU = 'FE_MENU_VERSION_EMPTY_NO_BACKGROUND'
-- HUD colour of the frontend menu's background, made transparent while the preview is open and given back after
PedPreview.BACKGROUND_COLOUR = 117
PedPreview.X = 0.5
-- a burst of changes (a swap takes one piece off and puts another on) gives one new clone
PedPreview.REFRESH_DELAY = 150
-- how long the frontend may take to be ready before the preview gives up (the page keeps the silhouette)
PedPreview.READY_TIMEOUT = 1500
-- between the clone and GivePedToPauseMenu: a ped given in the frame it is cloned, as the menu turns ready, is never
-- drawn, and that early give leaves the menu's slot empty until it closes (seen in game; 50 ms is enough)
PedPreview.GIVE_DELAY = 100

---Whether the preview is on for a convar value: anything but `0`, `false` or `off` (case-insensitive) is on.
---@param value any
---@return boolean
function PedPreview.enabled(value)
    if value == nil then return true end

    local text = tostring(value):match('^%s*(.-)%s*$'):lower()

    return text ~= '0' and text ~= 'false' and text ~= 'off'
end

---Whether the frontend menu lights the ped as the pause menu does (`SetPauseMenuPedLighting`): off by default, only
---`1`, `true` or `on` (case-insensitive) turns it on.
---@param value any
---@return boolean
function PedPreview.lighting(value)
    if value == nil then return false end

    local text = tostring(value):match('^%s*(.-)%s*$'):lower()

    return text == '1' or text == 'true' or text == 'on'
end

---The ped's horizontal place on screen for a convar value: a fraction of the width (a comma works too), kept within
---0.3–0.7 so the three panels stay on screen; anything else is the middle.
---@param value any
---@return number
function PedPreview.x(value)
    local number = tonumber(type(value) == 'string' and (value:gsub(',', '.')) or value)

    if not number or number ~= number then return PedPreview.X end

    return math.min(0.7, math.max(0.3, number))
end

---Whether the preview may open now: on, not open yet, and the game's own pause menu closed (the frontend is one).
---@param enabled boolean
---@param active boolean
---@param pauseMenuActive boolean
---@return boolean
function PedPreview.canOpen(enabled, active, pauseMenuActive)
    return enabled and not active and not pauseMenuActive
end

return PedPreview
