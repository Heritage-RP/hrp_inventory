-- Item labels in the server's language (modules/items/labels.lua, modules/items/shared.lua). Run from the resource
-- folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/item_labels_spec.lua
-- Seen on a French server (2026-12-02): every item read in English (BATTLE RIFLE, CLOTH SCRAPS, PANTS…), in the page
-- and in other resources' messages that read `Items(name).label` (« Kit du test reçu : 1× Recipe Note »).

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local decode = dofile('tests/lua/json.lua')
local Labels = dofile('modules/items/labels.lua')

local function read(path)
    local file = io.open(path, 'rb')
    if not file then return nil end
    local text = file:read('a')
    file:close()
    return text
end

function vec3(x, y, z) return { x = x, y = y, z = z } end -- FXServer global used by a few items
function locale(key) return 'locale:' .. key end -- ox_lib global (fxmanifest ox_libs 'locale')

local function loadData(path)
    local source = read(path):gsub('`([^`]*)`', '"%1"')
    return assert(load(source, '@' .. path))()
end

local en = decode(read('locales/en.json'))
local fr = decode(read('locales/fr.json'))

-- ── labels.lua ──────────────────────────────────────────────────────────────────────────────────────────────────────
check('key is items.<name>', Labels.key('water') == 'items.water')
local dict = Labels.dictionary({ items = { water = 'Water', wood = 'Wood' }, other = 'x' }, { items = { water = 'Eau' } })
check('dictionary flattens nested objects', dict['items.wood'] == 'Wood' and dict.other == 'x')
check('dictionary overlays the language on en', dict['items.water'] == 'Eau')
check('dictionary skips a missing file', Labels.dictionary(nil, { items = { a = 'A' } })['items.a'] == 'A')
check('pick takes the locale key', Labels.pick(dict, 'water', 'Water!') == 'Eau')
check('pick falls back to the written label', Labels.pick(dict, 'stone', 'Stone') == 'Stone')
check('pick ignores an empty text', Labels.pick({ ['items.a'] = '' }, 'a', 'A') == 'A')
check('pick ignores a non-string', Labels.pick({ ['items.a'] = { 'x' } }, 'a', 'A') == 'A')
check('pick without dictionary', Labels.pick(nil, 'a', 'A') == 'A')
check('files: en only for en', #Labels.files('en') == 1 and Labels.files('en')[1] == 'locales/en.json')
check('files: en then the language', Labels.files('fr')[2] == 'locales/fr.json')
check('description key', Labels.descriptionKey('water') == 'item_descriptions.water')
local applied = Labels.apply({ ['items.a'] = 'Ah', ['item_descriptions.a'] = 'Une description' }, 'a',
    { label = 'A', description = 'A description', weight = 1 })
check('apply sets label and description', applied.label == 'Ah' and applied.description == 'Une description'
    and applied.weight == 1)
local kept = Labels.apply({}, 'b', { label = 'B', description = 'Kept' })
check('apply keeps what has no key', kept.label == 'B' and kept.description == 'Kept')
check('files: no path out of locales/', #Labels.files('../../server') == 1 and #Labels.files(nil) == 1)

-- ── every item of the fork has its label in en.json and fr.json ─────────────────────────────────────────────────────
local own, descriptions = {}, {}
for name, item in pairs(loadData('data/items.lua')) do
    own[name] = item.label
    descriptions[name] = item.description
end
for _, list in pairs(loadData('data/weapons.lua')) do
    for name, item in pairs(list) do own[name] = item.label end
end

local count = 0
for name, label in pairs(own) do
    count = count + 1
    local english, french = en.items and en.items[name], fr.items and fr.items[name]
    check(('%s: en.json items.%s is its label (%s)'):format(name, name, tostring(label)), english == label)
    check(('%s: fr.json items.%s (%s)'):format(name, name, tostring(french)), type(french) == 'string' and french ~= '')
end
for name, description in pairs(descriptions) do
    check(('%s: en.json item_descriptions.%s is its description'):format(name, name),
        en.item_descriptions and en.item_descriptions[name] == description)
    local french = fr.item_descriptions and fr.item_descriptions[name]
    check(('%s: fr.json item_descriptions.%s'):format(name, name), type(french) == 'string' and french ~= '')
end
for name in pairs(fr.item_descriptions or {}) do
    check('fr.json item_descriptions.' .. name .. ' is in en.json', en.item_descriptions[name] ~= nil)
end
check('every base item, weapon, ammo and component checked (' .. count .. ')', count > 200)
for name in pairs(en.items or {}) do check('en.json items.' .. name .. ' is an item of the fork', own[name] ~= nil) end
for name in pairs(fr.items or {}) do check('fr.json items.' .. name .. ' is in en.json', en.items[name] ~= nil) end
check('the French names of the screenshot', fr.items.WEAPON_BATTLERIFLE == 'Fusil de combat'
    and fr.items.cloth_scrap == 'Chutes de tissu' and fr.items.pants == 'Pantalon'
    and fr.items.crafting_recipe_note == 'Note de recette')
-- a worn piece reads like the slot it goes in
check('undershirt = slot T-shirt', fr.items.undershirt == fr.ui_slot_undershirt)
check('mask = slot Masque', fr.items.mask == fr.ui_slot_mask)

-- ── shared.lua: the item list each side builds ──────────────────────────────────────────────────────────────────────
-- A resource declaring items with its own locales (hrp-demo) and one without (hrp-plain), on a server running `lang`.
local resources = {
    ['hrp-demo'] = {
        ['items.json'] = '{ "items": { "wood": { "label": "Wood", "description": "Burns." }, '
            .. '"stone": { "label": "Stone", "description": "Heavy." }, "rope": { "label": "Rope" } } }',
        ['locales/en.json'] = '{ "hello": "Hi", "items": { "wood": "Wood", "rope": "Rope (en)" } }',
        ['locales/fr.json'] = '{ "items": { "wood": "Bois" }, "item_descriptions": { "wood": "Ça brûle." } }',
    },
    ['hrp-plain'] = {
        ['items.json'] = '{ "items": { "plank": { "label": "Plank" } } }',
    },
}
local order = { 'hrp-demo', 'hrp-plain' }

local function cfx(path)
    -- CfxLua extensions → Lua 5.4 (backtick hashes, safe navigation, compound assignment)
    local source = read(path):gsub('`([^`]*)`', '0'):gsub('([%w_%.]+)%?([%.%[])', '(%1 or {})%2')
    source = source:gsub('([%w_%.%[%]]+)%s*%+=%s*', '%1 = %1 + ')
    return assert(load(source, '@' .. path))
end

local function itemList(server, lang)
    local env = setmetatable({}, { __index = _G })
    local dictionary = Labels.dictionary(en, lang == 'en' and nil or decode(read(('locales/%s.json'):format(lang))))
    env.IsDuplicityVersion = function() return server end
    env.client = { imagepath = 'nui://ox_inventory/web/images' }
    env.cache = { resource = 'ox_inventory' }
    env.lib = {
        load = function(name) return loadData(name:gsub('%.', '/') .. '.lua') end,
        getLocales = function() return dictionary end,
        getLocaleKey = function() return lang end,
    }
    env.require = function(name) return dofile(name:gsub('%.', '/') .. '.lua') end
    env.json = { decode = decode, encode = function(value)
        local parts = {}
        for key, field in pairs(value) do parts[#parts + 1] = ('%s=%s'):format(key, tostring(field)) end
        return table.concat(parts, ' ')
    end }
    env.joaat = function(name) return name end
    env.exports = {}
    env.warn = function(message) io.write('warn ', message, '\n') end
    env.string = setmetatable({ strsplit = function(sep, text)
        local a, b = text:match('^([^' .. sep .. ']+)%' .. sep .. '(.+)$')
        return a, b
    end }, { __index = string })
    env.GetNumResources = function() return #order end
    env.GetResourceByFindIndex = function(i) return order[i + 1] end
    env.GetResourceState = function() return 'started' end
    env.GetNumResourceMetadata = function(resource, key)
        return key == 'hrp_inventory_items' and resources[resource] and 1 or 0
    end
    env.GetResourceMetadata = function() return 'items.json' end
    env.LoadResourceFile = function(resource, file) return resources[resource] and resources[resource][file] end
    env.AddEventHandler = function() end
    local chunk = cfx('modules/items/shared.lua')
    debug.setupvalue(chunk, 1, env)
    return chunk()
end

for _, side in ipairs({ { true, 'server' }, { false, 'client' } }) do
    local server, name = side[1], side[2]
    local fr_list = itemList(server, 'fr')
    check(name .. ' fr: weapon label in French', fr_list.WEAPON_BATTLERIFLE.label == 'Fusil de combat')
    check(name .. ' fr: base item label in French', fr_list.cloth_scrap.label == 'Chutes de tissu')
    check(name .. ' fr: ammo label in French', fr_list['ammo-shotgun'].label == 'Calibre 12')
    check(name .. ' fr: component label in French', fr_list.at_suppressor_light.label == 'Silencieux')
    check(name .. ' fr: cash is money', fr_list.cash == fr_list.money and fr_list.money.label == 'Argent')
    check(name .. ' fr: declared item from its resource fr.json', fr_list.wood.label == 'Bois')
    check(name .. ' fr: declared item falls back to its resource en.json', fr_list.rope.label == 'Rope (en)')
    check(name .. ' fr: declared item without key keeps items.json', fr_list.stone.label == 'Stone')
    check(name .. ' fr: declared description from its resource fr.json', fr_list.wood.description == 'Ça brûle.')
    check(name .. ' fr: declared description without key keeps items.json', fr_list.stone.description == 'Heavy.')
    check(name .. ' fr: base item description in French',
        fr_list.cloth_scrap.description == 'Des chiffons de tissu. De quoi refaire des vêtements.')
    check(name .. ' fr: resource without locales keeps items.json', fr_list.plank.label == 'Plank')

    local en_list = itemList(server, 'en')
    check(name .. ' en: weapon label in English', en_list.WEAPON_BATTLERIFLE.label == 'Battle Rifle')
    check(name .. ' en: base item label in English', en_list.cloth_scrap.label == 'Cloth Scraps')
    check(name .. ' en: declared item from its resource en.json', en_list.wood.label == 'Wood')
    check(name .. ' en: base item description in English',
        en_list.cloth_scrap.description == 'Rags of fabric. Can be turned into clothes.')

    -- a language the fork has no item labels for: en.json (ox_lib's base) → the English labels
    local de_list = itemList(server, 'de')
    check(name .. ' de: falls back to the English labels', de_list.pants.label == 'Pants')
end

if failures > 0 then
    io.write(failures, ' failure(s)\n')
    os.exit(1)
end
