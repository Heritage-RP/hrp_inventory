-- Magazine sizes set by the server (PRODUCTION-SERVER#903). Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/clip_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local function read(path)
    local file = assert(io.open(path))
    local text = file:read('a')
    file:close()
    return (text:gsub('\r\n', '\n'))
end

local Clip = dofile('modules/weapon/clip.lua')

local sizes = Clip.sizes({ WEAPON_MG = 50, weapon_gusenberg = 50.0, WEAPON_A = 0, WEAPON_B = 1.5, WEAPON_C = '12', [1] = 5 })
check('a whole number of rounds is kept, the name in any case', sizes.WEAPON_MG == 50 and sizes.WEAPON_GUSENBERG == 50)
check('anything else is left out', sizes.WEAPON_A == nil and sizes.WEAPON_B == nil and sizes.WEAPON_C == nil and sizes[1] == nil)
check('no convar, no size', next(Clip.sizes(nil)) == nil and next(Clip.sizes('x')) == nil)

check('a smaller size caps the magazine', Clip.limit(54, 50) == 50)
check('a larger size never loads more than the game takes', Clip.limit(6, 12) == 6)
check('a weapon without a size keeps the game one', Clip.limit(30, nil) == 30)

check('a larger size asks for the extended magazine', Clip.extended('WEAPON_GUSENBERG', 30, 50) == 'COMPONENT_GUSENBERG_CLIP_02')
check('no component when the magazine is large enough', Clip.extended('WEAPON_MG', 54, 50) == nil and Clip.extended('WEAPON_PISTOL', 12, nil) == nil)

-- The reload counts with the capped size everywhere: a raw GetMaxAmmoInClip there would load past it
local client = read('client.lua')
local _, raw = client:gsub('GetMaxAmmoInClip%(', '')
local _, capped = client:gsub('Weapon%.ClipSize%(', '')
check('client.lua reads the magazine size through Weapon.ClipSize only', raw == 0 and capped == 2)
check('the rules are sent to the clients', read('fxmanifest.lua'):find("'modules/weapon/clip.lua'", 1, true) ~= nil)
-- A weapon loaded before the size was set holds more than it: nothing to add, never a negative count
check('a magazine over its size takes nothing', client:find('if currentAmmo >= clipSize then return end', 1, true) ~= nil)

if failures > 0 then os.exit(1) end
