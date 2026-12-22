-- The price of one weapon part, from Config.General.price. Shared: the menu shows it, the server charges it.
local metals = {
    Gold = "gold", Silver = "silver", ["Blued Steel"] = "bluesteel", ["Browned Steel"] = "brownsteel",
    ["Blackened Steel"] = "blacksteel", Copper = "copper", Nickel = "nickle", Brass = "brass", Iron = "iron",
}
local parts = { barrel = true, trigger = true, cylinder = true, frontsight = true, frame = true, scope = true, decalcolor = true }
local kinds = {
    comp = { scope = "sight", rifling = "rifling", other = "barrel", wrap = "wrap" },
    decal = { cylinder = "decalextra", frame = "decalframe", barrel = "decalbarrel" },
}
local simple = { variant = "variant", gripbody = "griptype", grip = "gripdecal", wrapcolor = "wrapcolor" }

function CompPrice(l)
    local p, key = Config.General.price, nil
    if l.confirmed ~= 1 then return nil end
    if simple[l.comp] then key = simple[l.comp]
    elseif kinds[l.comp] then key = kinds[l.comp][l.type]
    elseif parts[l.comp] then key = metals[l.label] end
    return key and p[key] or nil
end
