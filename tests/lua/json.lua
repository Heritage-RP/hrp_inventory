-- A small JSON decoder for the specs (plain Lua 5.4 has none; FiveM's `json` is not there): objects, arrays,
-- strings with escapes (\uXXXX as UTF-8), numbers, true / false / null. `dofile('tests/lua/json.lua')(text)`.

local function utf8char(code)
    return utf8.char(code)
end

return function(text)
    local pos = 1

    local function fail(what)
        error(('JSON: %s at byte %d'):format(what, pos), 0)
    end

    local function skip()
        pos = text:find('[^ \t\r\n]', pos) or #text + 1
    end

    local value

    local function str()
        pos = pos + 1
        local parts = {}
        while true do
            local c = text:sub(pos, pos)
            if c == '' then fail('unterminated string') end
            if c == '"' then pos = pos + 1; break end
            if c == '\\' then
                local e = text:sub(pos + 1, pos + 1)
                local map = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }
                if map[e] then
                    parts[#parts + 1] = map[e]
                    pos = pos + 2
                elseif e == 'u' then
                    local code = tonumber(text:sub(pos + 2, pos + 5), 16) or fail('bad \\u escape')
                    pos = pos + 6
                    if code >= 0xD800 and code <= 0xDBFF and text:sub(pos, pos + 1) == '\\u' then
                        local low = tonumber(text:sub(pos + 2, pos + 5), 16) or fail('bad \\u escape')
                        code = 0x10000 + (code - 0xD800) * 0x400 + (low - 0xDC00)
                        pos = pos + 6
                    end
                    parts[#parts + 1] = utf8char(code)
                else
                    fail('bad escape')
                end
            else
                local stop = text:find('["\\]', pos) or #text + 1
                parts[#parts + 1] = text:sub(pos, stop - 1)
                pos = stop
            end
        end
        return table.concat(parts)
    end

    function value()
        skip()
        local c = text:sub(pos, pos)
        if c == '{' then
            local object = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == '}' then pos = pos + 1; return object end
            while true do
                skip()
                if text:sub(pos, pos) ~= '"' then fail('expected a key') end
                local key = str()
                skip()
                if text:sub(pos, pos) ~= ':' then fail('expected :') end
                pos = pos + 1
                object[key] = value()
                skip()
                local sep = text:sub(pos, pos)
                pos = pos + 1
                if sep == '}' then return object end
                if sep ~= ',' then fail('expected , or }') end
            end
        elseif c == '[' then
            local array = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == ']' then pos = pos + 1; return array end
            while true do
                array[#array + 1] = value()
                skip()
                local sep = text:sub(pos, pos)
                pos = pos + 1
                if sep == ']' then return array end
                if sep ~= ',' then fail('expected , or ]') end
            end
        elseif c == '"' then
            return str()
        elseif text:sub(pos, pos + 3) == 'true' then
            pos = pos + 4; return true
        elseif text:sub(pos, pos + 4) == 'false' then
            pos = pos + 5; return false
        elseif text:sub(pos, pos + 3) == 'null' then
            pos = pos + 4; return nil
        else
            local number = text:match('^-?%d+%.?%d*[eE]?[-+]?%d*', pos)
            if not number or number == '' then fail('unexpected character') end
            pos = pos + #number
            return tonumber(number)
        end
    end

    local result = value()
    skip()
    if pos <= #text then fail('trailing characters') end
    return result
end
