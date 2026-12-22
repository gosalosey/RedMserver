# sb_stables

Stables for VORP: buy, trade in and sell horses and wagons, fit tack, buy feed, and a bond that grows while you ride.
It replaces `vorp_stables` (both use the same `stables` table: never run them together).

| Key | What |
| --- | --- |
| G at a stable door | open the stable |
| H | whistle for your horse |
| J | send for your wagon, or send it back when next to it |
| U at the wagon | open the wagon |
| Right mouse on the horse, then B / R / V / Z | brush / feed / follow or stay / how is it doing |
| In the saddle, standing still: B / R | brush / feed (not with a gun in hand) |
| F near the horse | send it home |
| Ctrl + X while riding | rear up (from bond 3) |
| /myhorse | how your horse is doing |

Everything you may want to change is in `config.lua`: prices, breeds, where they are sold, bond levels, limits.
Four stables (Saint Denis, Strawberry, Blackwater, Tumbleweed) are ready but closed: set `open = true`.

Tests: `lua tools/stables/test.lua "<this folder>"` from the server folder.
