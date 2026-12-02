--[[
Item labels in the server's language (Heritage-RP/PRODUCTION-SERVER#928 follow-up).

An item's label is the locale key `items.<name>` when a locale has it, else the label written with the item (its
description likewise: `item_descriptions.<name>`, else the description written with it):

- base items, weapons, ammo and components (`data/items.lua`, `data/weapons.lua`): the `items` object of this
  resource's `locales/*.json` — ox_lib's dictionary, `en.json` overlaid by the `ox:locale` file;
- items another resource declares (`hrp_inventory_items`, modules/items/declared.lua): the `items` object of THAT
  resource's `locales/en.json` and `locales/<ox:locale>.json` (listed in its fxmanifest `files` for the client), the
  same files its other texts use:

    { "items": { "wood": "Bois" }, "item_descriptions": { "wood": "De quoi faire un feu." } }

A missing key keeps the label of `data/items.lua` or of the `items.json` entry, so a language without the key, or a
resource without locales, shows what it showed before. Labels are resolved once, when the items load, on both sides:
the server's (`Items(name).label`, notifications, other resources' messages) and the client's (the page).

This file has no FiveM call: shared.lua reads the files and hands their decoded content here.
]]

local Labels = {}

--- The locale key of an item's label.
---@param name string
---@return string
function Labels.key(name)
    return 'items.' .. name
end

--- `source` (nested objects) flattened into `target` with dotted keys, as ox_lib does for its own dictionary.
local function flatten(source, target, prefix)
    for key, value in pairs(source) do
        local full = prefix and (prefix .. '.' .. tostring(key)) or tostring(key)
        if type(value) == 'table' then flatten(value, target, full) else target[full] = value end
    end
    return target
end

--- One dictionary from decoded locale files, the later ones overlaid on the earlier ones (`en`, then the language).
--- A file that is not an object (missing, invalid) is skipped.
---@param ... any decoded locale files
---@return table<string, any>
function Labels.dictionary(...)
    local dict = {}
    for i = 1, select('#', ...) do
        local decoded = select(i, ...)
        if type(decoded) == 'table' then flatten(decoded, dict) end
    end
    return dict
end

--- The label of item `name`: its key in `dict` when that is a non-empty string, else `fallback`.
---@param dict table<string, any>?
---@param name string
---@param fallback string?
---@return string?
function Labels.pick(dict, name, fallback)
    local text = dict and dict[Labels.key(name)]
    if type(text) == 'string' and text ~= '' then return text end
    return fallback
end

--- The locale key of an item's description (`item_descriptions.<name>`).
---@param name string
---@return string
function Labels.descriptionKey(name)
    return 'item_descriptions.' .. name
end

--- The description of item `name`: its key in `dict` when that is a non-empty string, else `fallback`.
---@param dict table<string, any>?
---@param name string
---@param fallback string?
---@return string?
function Labels.pickDescription(dict, name, fallback)
    local text = dict and dict[Labels.descriptionKey(name)]
    if type(text) == 'string' and text ~= '' then return text end
    return fallback
end

--- `item` (a definition of data/items.lua, data/weapons.lua or an items.json entry) with its label and description
--- in the language of `dict`.
---@param dict table<string, any>?
---@param name string
---@param item table
---@return table item
function Labels.apply(dict, name, item)
    item.label = Labels.pick(dict, name, item.label)
    item.description = Labels.pickDescription(dict, name, item.description)
    return item
end

--- The locale files a resource's item labels come from, in overlay order: `en.json`, then the language's.
---@param lang string? the `ox:locale` key (ox_lib's `lib.getLocaleKey()`)
---@return string[]
function Labels.files(lang)
    local files = { 'locales/en.json' }
    if type(lang) == 'string' and lang ~= '' and lang ~= 'en' and lang:match('^[%w%-_]+$') then
        files[2] = ('locales/%s.json'):format(lang)
    end
    return files
end

return Labels
