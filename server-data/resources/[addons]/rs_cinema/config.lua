Config = {}

Config.RandomTransitions = false
Config.Command ="menucine"
Config.job = "cinema"
Config.Shows = Globals.Shows
Config.Projections = Globals.Projections
Config.Movies = Globals.Movies
Config.Curtains = {
	["SAINTDENIS"] = vector3(2546.522, -1307.835, 48.26664)
}

Config.Soundsets = {
	["Curtain_Open_Music"] = "3160317806_action",
	["Curtain_Opens_Music"] = "2245181467_action",
	["Escape_Noose_Curtain_Music"] = "4224921010_action"
}

Config.CreatedEntries = {}

Config.Language = {
    Play = "A show is already playing",
    Theatre = "Theatre",
    Thedesc = "Select a show to start",
    Open = "Open Curtains",
    Opendesc = "Opens the theatre curtains",
    Close = "Close Curtains",
    Closedesc = "Closes the theatre curtains",
    Movie = "Movies",
    Moviesa = "Select a movie to play in Saint Denis",
    Movieba = "Select a movie to play in Blackwater",
    Movieva = "Select a movie to play in Valentine",
    Menu = "Show Menu",
    Menutext = "Entertainment Menu",
    Ini = "Start the show",
    Selec = "Select a Show",
    Men = "Theatre Menu",
    NoJob = "Only the show manager can open this menu",
    Zone = "You are not inside a theatre or picture hall",
    Noty = "Performing Arts",
    Biga = "Big Band A",
    Bigb = "Big Band B",
    Bullet = "Bullet Catch",
    Cana = "Cancan A",
    Canb = "Cancan B",
    Scape = "Escape Artist",
    Lasso = "Rope Escape",
    Fire = "Fire Eater",
    Firea = "Fire Dance A",
    Fireb = "Fire Dance B",
    Forze = "Test of Strength",
    Circus = "Circus Oddities",
    Snakea = "Snake Dance A",
    Snakeb = "Snake Dance B",
    Forzea = "Strongwoman",
    Dance = "Sword Dance",
    Bear = "The Bear",
    Josiah = "Josiah",
    Secre = "The Secret of Human Flight",
    Sauva = "Saviors and Savages",
    Ghost = "Ghost Story",
    Direc = "The Curse of Direct Current",
    Daughter = "The Farmer's Daughter",
    Medicine = "Modern Medicine",
    World = "The World's Strongest Man",
    Drawing = "Drawing for the Fiancé",
    Bear2 = "The Bear 2",
    Josiah2 = "Josiah 2",
    Secre2 = "The Secret of Human Flight 2",
    Sauva2 = "Saviors and Savages 2",
    Ghost2 = "Ghost Story 2",
    Film = "MOVIES",
    Filme = "Select a movie",
}

Config.Language.NotHere = "Use this reel inside the picture hall in %s"
Config.Language.NotStage = "Use this ticket inside the Theatre Raleur in Saint Denis"

-- Copper Creek: who runs shows, and where the halls and the stage are (the server checks tickets and reels against these)
Config.Jobs = { cinema = true }                      -- jobs that may open the manager menu (admins always can)
Config.HallRadius = 20.0                             -- how close to a picture hall's middle counts as inside it
Config.Halls = {
    SaintDenis = vector3(2697.16, -1353.54, 48.54),
    Blackwater = vector3(-778.88, -1362.68, 44.09),
    Valentine  = vector3(-348.01, 697.84, 117.66),
}
Config.Stage = vector3(2546.49, -1299.39, 48.68)     -- Theatre Raleur, Saint Denis
Config.StageRadius = 45.0
