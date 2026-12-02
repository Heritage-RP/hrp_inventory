-- Fork checks (PRODUCTION-SERVER#928): the character preview of the inventory, modules/pedpreview/shared.lua.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/pedpreview_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local PedPreview = dofile('modules/pedpreview/shared.lua')

check('the convars are inventory:pedpreview and inventory:pedx',
    PedPreview.CONVAR == 'inventory:pedpreview' and PedPreview.CONVAR_X == 'inventory:pedx')
check('the frontend menu has no background', PedPreview.MENU == 'FE_MENU_VERSION_EMPTY_NO_BACKGROUND')

check('on by default', PedPreview.enabled(nil) and PedPreview.enabled('1') and PedPreview.enabled(''))
check('off with 0, false or off', not PedPreview.enabled('0') and not PedPreview.enabled(' False ')
    and not PedPreview.enabled('OFF') and not PedPreview.enabled(0) and not PedPreview.enabled(false))

check('the ped is in the middle by default', PedPreview.x(nil) == 0.5 and PedPreview.x('') == 0.5 and PedPreview.x('left') == 0.5)
check('a fraction of the screen width, a comma too', PedPreview.x('0.62') == 0.62 and PedPreview.x('0,55') == 0.55
    and PedPreview.x(0.4) == 0.4)
check('the three panels stay on screen', PedPreview.x('0.95') == 0.7 and PedPreview.x(-1) == 0.3)
check('not a number is the middle', PedPreview.x(0 / 0) == 0.5)

check('opens when on, closed and the pause menu shut', PedPreview.canOpen(true, false, false))
check('not when off', not PedPreview.canOpen(false, false, false))
check('not twice', not PedPreview.canOpen(true, true, false))
check('not over the pause menu', not PedPreview.canOpen(true, false, true))

-- PRODUCTION-SERVER#954: the pause menu's light made the ped stand out over the inventory
check('the light convar is inventory:pedlight', PedPreview.CONVAR_LIGHT == 'inventory:pedlight')
check('no pause-menu light by default', not PedPreview.lighting(nil) and not PedPreview.lighting('0')
    and not PedPreview.lighting('') and not PedPreview.lighting('yes please'))
check('the light with 1, true or on', PedPreview.lighting('1') and PedPreview.lighting(' TRUE ')
    and PedPreview.lighting('on') and PedPreview.lighting(1) and PedPreview.lighting(true))

-- client.lua opens it with the inventory, closes it with it, and lets the frontend menu through canOpenInventory
do
    local file = assert(io.open('client.lua', 'r'))
    local source = file:read('a')
    file:close()

    local opens = select(2, source:gsub('PedPreview%.open%(%)', ''))
    check('every way of opening the inventory opens the preview', opens >= 3)
    check('closing the inventory closes the preview', source:find('Utils%.blurOut%(%)%s+PedPreview%.close%(%)') ~= nil)
    check('the preview frontend is not taken for the pause menu',
        source:find('IsPauseMenuActive%(%) and not PedPreview%.owns%(%)') ~= nil)
    check('other resources can refresh the preview', source:find("exports%('refreshPedPreview', PedPreview%.refresh%)") ~= nil)
end

-- modules/pedpreview/client.lua against stubbed natives and a frame scheduler (PRODUCTION-SERVER#928, seen in game on
-- 2026-12-02): a ped given to the frontend menu in the same frame it is cloned, as the menu turns ready, is never
-- drawn, and a too-early give leaves the menu's slot empty until it closes. It must wait GIVE_DELAY first.
do
    local now, threads, calls = 0, {}, {}
    local readyAt, nextId = 0, 100

    local function log(name, ...) calls[#calls + 1] = { name = name, at = now, args = { ... } } end
    local function last(name)
        for i = #calls, 1, -1 do if calls[i].name == name then return calls[i] end end
    end
    local function count(name)
        local n = 0
        for _, c in ipairs(calls) do if c.name == name then n = n + 1 end end
        return n
    end

    local env = setmetatable({
        GetConvar = function(_, default) return default end,
        SendNUIMessage = function(m) log('nui', m.data.active) end,
        ClearPedInPauseMenu = function() log('clear') end,
        ClonePed = function() nextId = nextId + 1; log('clone', nextId); return nextId end,
        DoesEntityExist = function() return true end,
        DeleteEntity = function(e) log('delete', e) end,
        SetEntityVisible = function() end, SetEntityCollision = function() end,
        SetEntityInvincible = function() end, FreezeEntityPosition = function() end,
        GivePedToPauseMenu = function(ped) log('give', ped) end,
        SetPauseMenuPedLighting = function(on) log('light', on) end, SetPauseMenuPedSleepState = function() end,
        GetHudColour = function() return 1, 2, 3, 4 end, ReplaceHudColourWithRgba = function() end,
        ActivateFrontendMenu = function() log('activate') end,
        IsFrontendReadyForControl = function() return now >= readyAt end,
        GetGameTimer = function() return now end,
        TakeControlOfFrontend = function() end, SetMouseCursorVisible = function(on) log('cursor', on) end,
        ReleaseControlOfFrontend = function() end, SetFrontendActive = function() end,
        IsPauseMenuActive = function() return false end,
        GetCurrentFrontendMenuVersion = function() return 0 end,
        joaat = function() return 0 end,
        PlayerPedId = function() return 1 end,
        cache = { ped = 1, resource = 'ox_inventory' },
        HrpLog = { debug = function(msg) log('debug', msg) end, warn = function(msg) log('warn', msg) end },
        AddEventHandler = function() end,
        CreateThread = function(fn) threads[#threads + 1] = { co = coroutine.create(fn), wake = now } end,
        Wait = function(ms) coroutine.yield(ms or 0) end,
        require = function() return dofile('modules/pedpreview/shared.lua') end,
    }, { __index = _G })

    local PedPreview = assert(loadfile('modules/pedpreview/client.lua', 't', env))()

    -- one frame is 16 ms: every thread that is due runs until its next Wait
    local function run(ms)
        local stop = now + ms
        while now < stop do
            for _, t in ipairs(threads) do
                if coroutine.status(t.co) ~= 'dead' and t.wake <= now then
                    local ok, waited = coroutine.resume(t.co)
                    assert(ok, waited)
                    t.wake = now + math.max(waited or 0, 1)
                end
            end
            now = now + 16
        end
    end

    check('the give waits after the clone', type(PedPreview.GIVE_DELAY) == 'number' and PedPreview.GIVE_DELAY >= 50)

    readyAt = 48
    PedPreview.open()
    run(1000)
    local clone, give = last('clone'), last('give')
    check('opening gives the ped to the frontend menu', clone ~= nil and give ~= nil and give.args[1] == clone.args[1])
    check('not in the frame it is cloned: GIVE_DELAY later',
        clone ~= nil and give ~= nil and give.at - clone.at >= (PedPreview.GIVE_DELAY or math.huge))
    check('the given ped gets no pause-menu light by default (#954)', last('light') and last('light').args[1] == false)
    check('the page shows the see-through middle once the ped is given', last('nui') and last('nui').args[1] == true
        and last('nui').at >= (give and give.at or math.huge))

    -- PRODUCTION-SERVER#953: the frontend's cursor showed again behind the page's; it is hidden at every frame
    local cursorsBefore = count('cursor')
    run(320)
    check('the game cursor is hidden at every frame while the preview is open (#953)', count('cursor') - cursorsBefore >= 15)
    check('the game cursor is only ever hidden', last('cursor') and last('cursor').args[1] == false)

    -- a clothing change: a new clone, given GIVE_DELAY later too
    PedPreview.refresh()
    run(1000)
    local reclone, regive = last('clone'), last('give')
    check('a refresh gives a new clone', reclone ~= clone and regive ~= give and regive.args[1] == reclone.args[1])
    check('a refresh waits GIVE_DELAY before the give too', regive.at - reclone.at >= (PedPreview.GIVE_DELAY or math.huge))
    PedPreview.close()
    run(100)
    local cursorsClosed = count('cursor')
    run(320)
    check('closed: the cursor is left alone', count('cursor') == cursorsClosed)

    -- open, close and open again: one loop hides the cursor, not two
    PedPreview.open()
    run(16)
    PedPreview.close()
    PedPreview.open()
    run(1000)
    local reopened = count('cursor')
    run(320)
    check('reopened at once: one hide per frame, not two', count('cursor') - reopened <= 21)
    PedPreview.close()
    run(100)

    -- the inventory closes while the clone waits: nothing is given, the page keeps the silhouette, no warning
    local gives, warns = count('give'), count('warn')
    readyAt = now
    PedPreview.open()
    run(32)
    PedPreview.close()
    run(1000)
    check('closed during the wait: nothing given', count('give') == gives)
    check('closed during the wait: no warning', count('warn') == warns)
    check('closed during the wait: the page is told the preview is off', last('nui') and last('nui').args[1] == false)
end

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
