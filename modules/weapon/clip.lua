-- Magazine sizes set by the server (PRODUCTION-SERVER#903): pure rules, tested in tests/lua/clip_spec.lua. No natives here.
-- The replicated convar `inventory:clipsizes` is a JSON object, weapon name -> rounds: {"WEAPON_MG": 50}

local Clip = {}

--- The sizes of the convar; anything but a whole number of rounds above 0 is left out.
--- @param raw any decoded convar
--- @return table<string, integer>
function Clip.sizes(raw)
    local sizes = {}
    if type(raw) ~= 'table' then return sizes end

    for name, size in pairs(raw) do
        if type(name) == 'string' and type(size) == 'number' and size >= 1 and size % 1 == 0 then
            sizes[name:upper()] = math.tointeger(size)
        end
    end

    return sizes
end

--- How many rounds a magazine takes: the game's size, or the server's when it is smaller.
--- @param native integer GetMaxAmmoInClip
--- @param size integer|nil the server's size
--- @return integer
function Clip.limit(native, size)
    return size and size < native and size or native
end

--- The component that makes room for a size over the weapon's own magazine: its extended one.
--- @param model string WEAPON_GUSENBERG
--- @param native integer GetMaxAmmoInClip
--- @param size integer|nil the server's size
--- @return string|nil
function Clip.extended(model, native, size)
    if size and size > native then return (model:upper():gsub('^WEAPON_', 'COMPONENT_')) .. '_CLIP_02' end
end

return Clip
