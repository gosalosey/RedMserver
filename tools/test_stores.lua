-- lua test_stores.lua "<vorp_stores folder>" : selling and buying through the real server script
GetResourceState=GetResourceState or function() return "missing" end; local R=arg[1]; local H,CB,n={}, {},0
local function ok(v,m) n=n+1; if not v then error('FAILED: '..m,2) end end
Lang='English'; vector3=function()return{} end; vector4=vector3; GetHashKey=function()return 0 end; joaat=GetHashKey
math.tointeger=math.tointeger; Wait=function()end; CreateThread=function(f)f()end
local money,inv=0,{wood={id=1,name='wood',count=500},iron={id=2,name='iron',count=10}}
local char={firstname='a',lastname='b',money=100,gold=0,addCurrency=function(_,t) money=money+t end,removeCurrency=function(_,t) money=money-t end}
local Core={getUser=function()return{getUsedCharacter=char}end,NotifyRightTip=function()end,NotifyObjective=function()end,Callback={Register=function(k,f)CB[k]=f end}}
local I={}; function I:getItemById(_,id) for _,v in pairs(inv) do if v.id==id then return v end end end
function I:subItemById(_,id,_,_,q) local v=I:getItemById(0,id); v.count=v.count-q end
function I:canCarryItem()return true end; function I:canCarryWeapons()return true end; function I:addItem(_,i,q) inv[i]=inv[i] or{id=9,name=i,count=0}; inv[i].count=inv[i].count+q end
function I:getUserInventoryWeapons() return {} end
exports={vorp_core={GetCore=function()return Core end},vorp_inventory=I}
GetCurrentResourceName=function()return'vorp_stores'end; TriggerClientEvent=function()end
RegisterServerEvent=function(k,f) H[k]=f end; RegisterNetEvent=RegisterServerEvent; AddEventHandler=function(k,f) H[k]=f end
for _,f in ipairs{'config.lua','shared/buyitemsCFG.lua','shared/sellitemsCFG.lua','shared/economy.lua','shared/language.lua','server/server.lua'} do assert(loadfile(R..'/'..f))() end
H.onResourceStart('vorp_stores'); source=1
local function sell(i,v,s) H['vorp_stores:Client:sellItems']({[i]=v},s or 'Valentine') end
local function near(a,b) return math.abs(a-b)<1e-6 end
local function P0(i,s) for _,v in ipairs(Config.SellItems[s or 'Valentine']) do if v.itemName==i then return v.sellprice end end end; local W=P0('wood'); ok(W>=.04 and W<=.06,'wood')
sell('wood',{quantity=100,price=0.05,currency='cash',item={id=1}}); ok(near(money,100*W) and inv.wood.count==400,'100 wood = $5')
sell('wood',{quantity=10,price=1e6,currency='gold',item={id=1}}); ok(near(money,110*W),'a made-up price is ignored')
for _,q in ipairs{-5,0,.5,1e9,'x'} do sell('wood',{quantity=q,price=1,currency='cash',item={id=1}}) end; ok(near(money,110*W) and inv.wood.count==390,'bad amounts')
sell('wood',{quantity=1,price=1,currency='cash'}); sell('nothing',{quantity=1,price=9,item={id=1}}); sell('wood',{quantity=1,item={id=1}},'Nowhere'); ok(near(money,110*W),'nonsense')
sell('iron',{quantity=1,price=.07,currency='cash',item={id=1}}); ok(near(money,110*W),'another item than named')
money=0; H['vorp_stores:Client:buyItems']({goldpan={quantity=1,price=0,currency='cash',label='x'}},'Valentine'); ok(money<=-12 and money>=-18,'a free pan is not free: '..money)
money=0; H['vorp_stores:Client:buyItems']({goldpan={quantity=2,price=-500,currency='cash'}},'Valentine'); ok(money<=-24 and money>=-36,'two pans cost double')
for s,l in pairs(Config.SellItems) do for _,v in ipairs(l) do ok(type(v.sellprice)=='number',s..v.itemName); ok(v.itemName~='gold_flakes' or v.category=='materials','cat') if v.itemName:lower()=='weapon_melee_knife' then ok(v.sellprice<=.56,'knife') end end end
for _,s in ipairs{'Valentine','Rhodes','Strawberry','Blackwater','Armadillo','Tumbleweed','StDenis','Vanhorn'} do local c=0; for _,v in ipairs(Config.SellItems[s]) do if v.category=='materials' then c=c+1 end end; ok(c==21,s) end
-- what a tree or rock is worth
local P={} for _,v in ipairs(Config.SellItems.Valentine) do P[v.itemName]=v.sellprice end
-- no shop may pay as much as any shop asks
local low={}; for _,l in pairs(Config.BuyItems) do for _,i in ipairs(l) do local k=i.itemName:lower(); low[k]=math.min(low[k] or 1e9,i.buyprice) end end
for s,l in pairs(Config.SellItems) do for _,i in ipairs(l) do local k=i.itemName:lower(); ok(not low[k] or i.sellprice<low[k],'loop '..s..' '..k) end end
local f,g=P0('gold_flakes'),P0('gold_nugget'); print(('a pan of gold $%.2f'):format(2*f+.04*g)); local bar=P0('goldbar'); ok(f<.3 and g>12*f and bar>10*g and bar<65,'gold is worth more at every step: '..f..' '..g..' '..bar); ok(P0('emerald')>50 and P0('ruby')>70 and P0('diamond')>100,'gems')
assert(loadfile(arg[2]..'/config.lua'))()
for c,y in pairs(Config.Yields) do local w=0; for _,a in ipairs(y.always) do w=w+P[a[1]]*(a[2]+a[3])/2 end for _,a in ipairs(y.extra) do w=w+P[a[1]]*a[2]/100*(a[3]+a[4])/2 end print(c,('$%.2f'):format(w)) end
print(n..' checks passed')
