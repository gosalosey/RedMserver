Config = {}
Config.Command      = 'posse'    -- opens the window; /posse accept and /posse decline answer the last posse invite
Config.ChatCommand  = 'pc'       -- /pc hello  = only the posse reads it
Config.MaxMembers   = 7          -- the most riders in one posse
Config.MaxFriends   = 100
Config.FriendsOnly  = true       -- only friends can be asked to ride along
Config.LeaderInvites = true      -- true: only the leader asks new riders, false: every member may
Config.InviteMinutes = 2         -- an unanswered posse invite runs out after this
Config.SeatMinutes  = 10         -- someone who loses connection keeps their place this long
Config.AskAgainSeconds = 60      -- wait this long before asking the same player again
Config.Blips        = true       -- members see each other on the map
Config.BlipSeconds  = 2
