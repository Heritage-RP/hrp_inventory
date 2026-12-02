-- Character preview, client side (fork patch, Heritage-RP/PRODUCTION-SERVER#928): rules and convars in
-- modules/pedpreview/shared.lua. client.lua opens it with the inventory and closes it with the inventory.

local PedPreview = require 'modules.pedpreview.shared'

local enabled = PedPreview.enabled(GetConvar(PedPreview.CONVAR, '1'))
local x = PedPreview.x(GetConvar(PedPreview.CONVAR_X, tostring(PedPreview.X)))
local active = false
local openings = 0
local clone ---@type number?
local background ---@type number[]?
local refreshAt ---@type number?

local function tellPage(on)
    SendNUIMessage({ action = 'setPedPreview', data = { active = on, x = x } })
end

local function dropClone()
    ClearPedInPauseMenu()

    if clone and DoesEntityExist(clone) then DeleteEntity(clone) end

    clone = nil
end

---A local, invisible clone of the player's ped, handed to the frontend menu (it draws its own copy) GIVE_DELAY later.
---Runs in a thread. True when the ped is given, or when the preview closed or cloned again meanwhile (nothing to do).
local function giveClone()
    dropClone()

    local ped = cache.ped or PlayerPedId()
    local made = ClonePed(ped, false, false, true)

    if not made or made == 0 then return false end

    clone = made
    SetEntityVisible(made, false, false)
    SetEntityCollision(made, false, false)
    SetEntityInvincible(made, true)
    FreezeEntityPosition(made, true)

    Wait(PedPreview.GIVE_DELAY)

    if not active or clone ~= made then return true end

    GivePedToPauseMenu(made, 1)
    SetPauseMenuPedLighting(PedPreview.lighting(GetConvar(PedPreview.CONVAR_LIGHT, '0')))
    SetPauseMenuPedSleepState(true)

    return true
end

local function restoreBackground()
    if background then
        ReplaceHudColourWithRgba(PedPreview.BACKGROUND_COLOUR, background[1], background[2], background[3], background[4])
        background = nil
    end
end

---Whether the frontend menu open now is the preview's (canOpenInventory must not take it for the pause menu).
---@return boolean
function PedPreview.owns()
    -- compared as unsigned: a hash may come back signed from one side and not from the other
    return active and (GetCurrentFrontendMenuVersion() & 0xFFFFFFFF) == (joaat(PedPreview.MENU) & 0xFFFFFFFF)
end

---Opens the empty frontend menu and gives it the player's ped; the page shows the see-through middle once it is there.
function PedPreview.open()
    if not PedPreview.canOpen(enabled, active, IsPauseMenuActive()) then return end

    active = true
    openings = openings + 1
    local opening = openings
    background = { GetHudColour(PedPreview.BACKGROUND_COLOUR) }
    ReplaceHudColourWithRgba(PedPreview.BACKGROUND_COLOUR, 0, 0, 0, 0)
    ActivateFrontendMenu(joaat(PedPreview.MENU), false, -1)

    CreateThread(function()
        local deadline = GetGameTimer() + PedPreview.READY_TIMEOUT

        while active and not IsFrontendReadyForControl() and GetGameTimer() < deadline do Wait(0) end

        if not active then return end

        if not IsFrontendReadyForControl() or not giveClone() then
            HrpLog.warn('ped preview unavailable', { reason = IsFrontendReadyForControl() and 'clone' or 'frontend' })
            return PedPreview.close()
        end

        -- the inventory closed while the clone waited for its give
        if not active then return end

        -- the page has the cursor: the frontend keeps neither its own nor its keys (Escape closes the inventory)
        TakeControlOfFrontend()
        tellPage(true)
        HrpLog.debug('ped preview opened', { x = x })

        -- hidden once, the frontend's cursor came back behind the page's (a new give, a click): hidden at every frame
        -- for as long as this opening lasts (PRODUCTION-SERVER#953)
        while active and openings == opening do
            SetMouseCursorVisible(false)
            Wait(0)
        end
    end)
end

---Takes the ped back and closes the frontend menu; the page falls back to the silhouette.
function PedPreview.close()
    if not active then return end

    active = false
    refreshAt = nil
    dropClone()
    ReleaseControlOfFrontend()
    SetFrontendActive(false)
    restoreBackground()
    tellPage(false)
end

---A new clone after the ped's look changed (a piece of clothing on or off), once a burst of changes is over.
function PedPreview.refresh()
    if not active then return end

    local first = refreshAt == nil
    refreshAt = GetGameTimer() + PedPreview.REFRESH_DELAY

    if not first then return end

    CreateThread(function()
        while refreshAt and GetGameTimer() < refreshAt do Wait(50) end

        refreshAt = nil

        if active and not giveClone() then
            HrpLog.warn('ped preview refresh failed', {})
        end
    end)
end

---The frontend closed by itself while the ped was shown in it: the page gets the silhouette back.
function PedPreview.check()
    if active and clone and not IsPauseMenuActive() then
        HrpLog.debug('ped preview closed by the game', {})
        PedPreview.close()
    end
end

AddEventHandler('onResourceStop', function(resource)
    if resource == cache.resource then PedPreview.close() end
end)

return PedPreview
