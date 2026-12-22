-- lua make_catalog.lua <vorp_stables/data.lua> <out catalog.lua> <reference folder> : horses and tack for sb_stables
dofile(arg[1]); local ref = ''
for _, f in ipairs({ 'bcc-stables/bcc-stables-main/config/horses.lua', 'bcc-stables/bcc-stables-main/config/comps.lua', 'rsg-horses/rsg-horses-main/shared/horse_comp.lua', 'rsg-horses/rsg-horses-main/shared/horse_settings.lua' }) do local h = io.open(arg[3] .. '/' .. f); ref = ref .. h:read('a'):lower(); h:close() end
local known = {}; for x in ref:gmatch('0x(%x+)') do known[tonumber(x, 16)] = true end; for x in ref:gmatch('%-?%d%d%d%d%d%d%d+') do known[tonumber(x) & 0xFFFFFFFF] = true end
local out = { '-- made by tools/stables/make_catalog.lua', 'Catalog = { horses = {' }
local function split(s) return (s:gsub('_PC$', ''):gsub('(%l)(%u)', '%1 %2'):gsub('_', ' ')) end
local FIX = { ['Greyovero'] = 'Grey Overo', ['Lightbuckskin'] = 'Light Buckskin', ['Rose Gray'] = 'Rose Grey', ['Butter Milk Buckskin'] = 'Buttermilk Buckskin', ['Chest Nutt Overo'] = 'Chestnut Overo' }
local l, odd = {}, {}
for m in pairs(Data.Horses) do if not m:find('Mangy') then
    local b, c = m:match('^A_C_Horse_(%w-)_(.+)$')
    if not b then b, c = m:find('Donkey') and 'Donkey' or 'Mule', m:find('Painted') and 'Painted' or 'Plain' end
    c = split(c); c = FIX[c] or c
    if not ref:find(m:lower(), 1, true) then odd[#odd + 1] = m end
    l[#l + 1] = ("    { '%s', '%s', '%s' },"):format(m, b, c)
end end
table.sort(l); for _, s in ipairs(l) do out[#out + 1] = s end
out[#out + 1] = '}, tack = {'
-- category, label, price factor on the old price / fixed price
local CAT = { { 'Saddles', 'Saddles', 8 }, { 'Blankets', 'Blankets', 4 }, { 'Saddlebags', 'Saddlebags', 12 }, { 'Stirrups', 'Stirrups', 4 }, { 'Saddle Horns', 'Saddle Horns', 3 }, { 'Bedrolls', 'Bedrolls', 5 }, { 'Lanterns', 'Lantern', 0, 8 }, { 'Masks', 'Masks', 0, 15 }, { 'Manes', 'Manes', 0, 1 }, { 'Tails', 'Tails', 0, 1 } }
local NAME = { Drealocks = 'Dreadlocks', Briad = 'Braided', Braid = 'Braided', ['Redemption Sindewinder'] = 'Redemption Sidewinder', All = 'Mask', Normal = 'Saddle Lantern', Standard = 'Saddlebags', Barroque = 'Baroque', ['Beaver Roping Castor'] = 'Beaver Roping' }
local total, unknown, seen = 0, {}, {}
for _, c in ipairs(CAT) do
    out[#out + 1] = ("    { key = '%s', label = '%s', items = {"):format(c[1], c[2])
    local t = {}
    for name, v in pairs(Data.Complements[c[1]]) do
        local h = {}
        for i = 1, #v - 1 do local x = tonumber(v[i]); if not seen[x] then seen[x] = true; total = total + 1; if known[x] then h[#h + 1] = ('0x%08X'):format(x) else unknown[#unknown + 1] = c[1] .. '/' .. name .. ' ' .. v[i]; h[#h + 1] = ('0x%08X'):format(x) end end end
        if #h > 0 then t[#t + 1] = { p = c[4] or math.max(1, math.floor(v[#v] * c[3] + .5)), n = NAME[name] or name, h = h } end
    end
    table.sort(t, function(a, b) if a.p ~= b.p then return a.p < b.p end return a.n < b.n end)
    for _, i in ipairs(t) do out[#out + 1] = ("        { '%s', %d, { %s } },"):format(i.n, i.p, table.concat(i.h, ', ')) end
    out[#out + 1] = '    } },'
end
out[#out + 1] = '} }'
local f = io.open(arg[2], 'w'); f:write(table.concat(out, '\n') .. '\n'); f:close()
print(#l .. ' horses, ' .. total .. ' tack pieces'); print('horses not in the second source:', table.concat(odd, ' ')); print('tack not in the second source:', #unknown, table.concat(unknown, '; '):sub(1, 900))
