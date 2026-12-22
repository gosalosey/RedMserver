---------------------------------------------------------------------------
-- /deliveries_coords: prints where you stand (or the boat you sit in) ready to paste into the config,
-- and whether that spot is in water. Use it to check every point before going live.
---------------------------------------------------------------------------
local on = Config.Admin.coordsCommand
if on == nil then on = Config.Debug end
if not on then return end

RegisterCommand('deliveries_coords', function()
    local ped = PlayerPedId()
    local ent = GetVehiclePedIsIn(ped, false)
    if ent == 0 then ent = ped end
    local c, h = GetEntityCoords(ent), GetEntityHeading(ent)
    local water = IsEntityInWater(ent)
    local v3 = ('vector3(%.2f, %.2f, %.2f)'):format(c.x, c.y, c.z)
    local v4 = ('vector4(%.2f, %.2f, %.2f, %.2f)'):format(c.x, c.y, c.z, h)
    print(('[fks-deliveries] %s  |  %s  |  %s'):format(v3, v4, water and 'IN WATER' or 'on land'))
    Notify(('%s\n%s'):format(v4, water and _L('coords_water') or _L('coords_land')), 'inform', 10000)
end, false)
