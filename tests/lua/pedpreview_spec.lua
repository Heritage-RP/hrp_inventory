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

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
