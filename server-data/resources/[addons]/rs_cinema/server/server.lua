-- rs_cinema (server), set up for Copper Creek: current VORP exports, and every show / film start is checked here
-- (the original let any client start shows for everyone).
local Core = exports.vorp_core:GetCore()
local Inv = exports.vorp_inventory
local isPlaying = false
local ActiveMovies = {}

local function notify(src, msg) Core.NotifyLeft(src, Config.Language.Noty, msg, "menu_textures", "cross", 3000, "COLOR_RED") end
local function norm(name) return string.lower(string.gsub(name or "", "%s+", "")) end
local function coords(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return nil end return GetEntityCoords(ped) end
local function isManager(src)
    if IsPlayerAceAllowed(src, 'group.admin') then return true end
    local u = Core.getUser(src)
    if not u then return false end
    if u.getGroup == 'admin' then return true end
    local c = u.getUsedCharacter
    return c ~= nil and Config.Jobs[c.job] == true
end
local function hallOf(src)                       -- the picture hall a player stands in (its key), or nil
    local at = coords(src)
    if not at then return nil end
    for town, pos in pairs(Config.Halls) do if #(at - pos) < Config.HallRadius then return town end end
    return nil
end
local function atStage(src) local at = coords(src) return at ~= nil and #(at - Config.Stage) < Config.StageRadius end
local function playFilm(town, movie)
    for _, player in ipairs(GetPlayers()) do
        if norm(hallOf(player)) == norm(town) then TriggerClientEvent("rs_cinema:PlayMovie", player, "MOVIE", town:upper(), movie) end
    end
end

RegisterCommand(Config.Command, function(source)
    if source == 0 then return end
    if isManager(source) then TriggerClientEvent("rs_cinema:openMenuCine", source)
    else notify(source, Config.Language.NoJob) end
end, false)

-- from the manager's menu only
RegisterNetEvent("rs_cinema:SyncPlayScene", function(scene)
    local src = source
    if not isManager(src) or not atStage(src) then return end
    if scene ~= "PBL_OPEN_SLOW" and scene ~= "PBL_CLOSE_SLOW" then return end
    TriggerClientEvent("rs_cinema:playScene", -1, scene)
end)
RegisterNetEvent("rs_cinema:SyncShow", function(show, projection, movie)
    local src = source
    if not isManager(src) or not atStage(src) or type(show) ~= "string" or not Config.Shows[show] or show == "MOVIE" then return end
    if isPlaying then return notify(src, Config.Language.Play) end
    TriggerClientEvent("rs_cinema:PlayShow", -1, show, projection, movie)
end)
RegisterNetEvent("rs_cinema:SyncMovie", function(_, projection, movie)
    local src = source
    if not isManager(src) or type(projection) ~= "string" or type(movie) ~= "string" or not Config.Movies[movie] then return end
    local here = hallOf(src)
    if not here or norm(here) ~= norm(projection) then return notify(src, Config.Language.Zone) end
    if ActiveMovies[norm(here)] then return notify(src, Config.Language.Play) end
    playFilm(here, movie)
end)

-- what clients report about what is playing
RegisterNetEvent("rs_cinema:SetPlaying", function(state) isPlaying = state == true end)
RegisterNetEvent("rs_cinema:SetMovie", function(cinemaName, state)
    if type(cinemaName) ~= "string" or not Config.Halls[cinemaName] then return end
    ActiveMovies[norm(cinemaName)] = state and true or nil
    TriggerClientEvent("rs_cinema:UpdateMovieStatus", -1, cinemaName, state)
end)

-- tickets (stage, Saint Denis) and film reels (one for each hall), bought at the box offices
local shows = { "BIGBAND_A", "BIGBAND_B", "BULLETCATCH", "CANCAN_A", "CANCAN_B", "ESCAPEARTIST", "ESCAPENOOSE", "FIREBREATH", "FIREDANCE_A",
    "FIREDANCE_B", "FLEXFIGHT", "ODDFELLOWS", "SNAKEDANCE_A", "SNAKEDANCE_B", "STRONGWOMAN", "SWORDDANCE" }
local films = { bear = "BEAR", josiah = "JOSIAH", flight = "SECRET_OF_MANFLIGHT", saviors = "SAVIORS_AND_SAVAGES", ghoststory = "GHOST_STORY",
    damnation = "DIRECT_CURRENT_DAMNATION", farmersdaughter = "FARMERS_DAUGHTER", modernmedicine = "MODERN_MEDICINE", strongestman = "WORLDS_STRONGEST_MAN",
    sweetheart = "SKETCHING_FOR_SWEETHEART", beartent = "BEAR_TENT", josiahtent = "JOSIAH_TENT", flighttent = "SECRET_OF_MANFLIGHT_TENT",
    saviorstent = "SAVIORS_AND_SAVAGES_TENT", ghoststorytent = "GHOST_STORY_TENT" }
local towns = { saintdenis = "SaintDenis", blackwater = "Blackwater", valentine = "Valentine" }
local townLabel = { SaintDenis = "Saint Denis", Blackwater = "Blackwater", Valentine = "Valentine" }

for _, show in ipairs(shows) do
    Inv:registerUsableItem("show_ticket_" .. show:lower(), function(data)
        local src = data.source
        Inv:closeInventory(src)
        if not atStage(src) then return notify(src, Config.Language.NotStage) end
        if isPlaying then return notify(src, Config.Language.Play) end
        if Inv:subItem(src, "show_ticket_" .. show:lower(), 1) == false then return end
        isPlaying = true
        TriggerClientEvent("rs_cinema:StartPlay", -1, show)
    end, GetCurrentResourceName())
end
for key, movie in pairs(films) do
    for tkey, town in pairs(towns) do
        local item = ("movie_disc_%s_%s"):format(key, tkey)
        Inv:registerUsableItem(item, function(data)
            local src = data.source
            Inv:closeInventory(src)
            if norm(hallOf(src)) ~= norm(town) then return notify(src, Config.Language.NotHere:format(townLabel[town])) end
            if ActiveMovies[norm(town)] then return notify(src, Config.Language.Play) end
            if Inv:subItem(src, item, 1) == false then return end
            ActiveMovies[norm(town)] = true
            playFilm(town, movie)
            SetTimeout(15000, function() ActiveMovies[norm(town)] = nil end)   -- the clients take over once it plays
        end, GetCurrentResourceName())
    end
end
print('[rs_cinema] ready: 3 picture halls and the Saint Denis stage')
