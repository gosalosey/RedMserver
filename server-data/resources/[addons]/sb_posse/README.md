# sb_posse
`/posse` opens the window (players, friends, posse). `/posse accept|decline|leave`, `/pc message` = posse chat. Settings: config.lua.
Friends are saved in `sb_posse_friends`. Posses live until the server restarts or one rider is left.

## Using it in another script
`ensure` that script after sb_posse. Server side (src = player server id):

| export | gives |
|---|---|
| `exports.sb_posse:GetMembers(src)` | server ids of everyone online in src's posse, src included; just `{ src }` when alone, so one loop does both |
| `exports.sb_posse:GetNearbyMembers(src, metres)` | the same, only those close by |
| `exports.sb_posse:GetPosse(src)` | `{ id, name, leader, leaderSrc, members = { { cid, src, name, leader, online } } }` or nil |
| `exports.sb_posse:InSamePosse(a, b)`, `IsLeader(src)`, `AreFriends(a, b)` | true / false |
| `exports.sb_posse:Notify(src, text, ms)` | a tip for the whole posse |

Server events (AddEventHandler, not for clients): `sb_posse:joined (src, posseId)`, `sb_posse:left (src, posseId)` (also when the
connection drops; `joined` again on return, and it can come twice), `sb_posse:changed (posse)`, `sb_posse:disbanded (posseId)`.
Client side: `exports.sb_posse:GetPosse()`, `exports.sb_posse:IsMember(serverId)`, event `sb_posse:client:changed (posse or nil)`.

    for _, member in ipairs(exports.sb_posse:GetNearbyMembers(source, 100.0)) do reward(member) end

Example: sb_bounties shares a whole mission this way. Tests of both: `lua E:/VORPCore-Fivem/tools/posse/test.lua "<[addons] folder>"`.
