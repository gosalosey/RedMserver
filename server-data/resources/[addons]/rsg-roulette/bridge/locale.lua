-- VORP port: replaces @rsg-core/shared/locale.lua (reads locales/en.json, overlays rsg:locale/ox:locale if set)
local strings = {}
local function load(lang)
    local raw = LoadResourceFile(GetCurrentResourceName(), ('locales/%s.json'):format(lang))
    return raw and json.decode(raw) or {}
end
strings = load('en')
local lang = GetConvar('rsg:locale', GetConvar('ox:locale', 'en'))
if lang ~= 'en' then for k, v in pairs(load(lang)) do strings[k] = v end end

function locale(key, ...)
    local s = strings[key] or key
    if select('#', ...) > 0 then
        local ok, out = pcall(string.format, s, ...)
        if ok then return out end
    end
    return s
end
