local R="E:/VORPCore-Fivem/server-data/resources/[VORP]/vorp_medic/"
local function cut(f,a,b) local t=io.open(R..f,"rb"):read("a"):gsub("\r","") local i=assert(t:find(a,1,true),a) local j=assert(t:find(b,i,true),b) return t:sub(i,j-1) end
local V=setmetatable({},{__sub=function(a,b) return setmetatable({d=math.abs(a.x-b.x)},{__len=function(s) return s.d end}) end})
local function vec(x) return setmetatable({x=x},getmetatable(V)) end
local pos,hp,core,dead,bag,got={},{},{},{},0,nil
local function mk() local E=setmetatable({},{__index=_G}) E.H={} E.RegisterNetEvent=function(n,f) E.H[n]=f end E.AddEventHandler=E.RegisterNetEvent return E end
local sv,cl=mk(),mk() local clock=10000
sv.source=1 sv.GetPlayerPed=function(p) return pos[p] and p or 0 end sv.GetEntityCoords=function(p) return vec(pos[p]) end sv.GetPlayerName=function(p) return pos[p] and "x" end
sv.GetPlayers=function() local t={} for k in pairs(pos) do t[#t+1]=tostring(k) end return t end
sv.Core={getUser=function(i) return {getUsedCharacter={isdead=dead[i]}} end,NotifyObjective=function() end}
sv.T={Player={},Duty={}} sv.isOnDuty=function() return true end sv.GetCurrentResourceName=function() return "x" end sv.SetTimeout=function() end
local use={} sv.Inv={closeInventory=function() end,registerUsableItem=function(_,n,f) use[n]=f end,subItemById=function() if bag<1 then return false end bag=bag-1 return true end}
sv.Config={Items={bandage={health=50,stamina=100},syringe={revive=true,mustBeOnDuty=true}}}
local revived sv.TriggerClientEvent=function(n,to,...) if n:find("HealPlayer") then got=to if to==1 then cl.H[n](...) end elseif n:find("Choose") then cl.H[n](...) elseif n:find("ReviveAnim") then revived=true end end
cl.TriggerServerEvent=function(n,...) sv.H[n](...) end
cl.PlayerPedId=function() return 1 end cl.PlayerId=function() return 1 end cl.GetPlayerServerId=function(p) return p end cl.GetPlayerPed=function(p) return p end
cl.IsPlayerDead=function() return dead[1] end cl.IsPedDeadOrDying=function(p) return dead[p] or false end cl.GetGameTimer=function() return clock end
cl.GetEntityMaxHealth=function() return 200 end cl.GetEntityHealth=function(p) return hp[p] end cl.SetEntityHealth=function(p,v) hp[p]=v end
cl.GetAttributeCoreValue=function(_,c) return core[c] end cl.SetAttributeCoreValue=function(_,c,v) core[c]=v end cl.ChangePedStamina=function() end
cl.GetActivePlayers=function() local t={} for k in pairs(pos) do t[#t+1]=k end return t end cl.GetEntityCoords=function(p) return vec(pos[p]) end cl.Core={NotifyRightTip=function() end}
assert(load(cut("server/main.lua","local REACH","CreateThread(function()").."\n"..cut("server/main.lua","    for key, value in pairs(Config.Items)","end)\n\n--* ALERTS"),"s","t",sv))()
assert(load(cut("client/main.lua","local function isHurt",'RegisterNetEvent("vorp_medic:Client:AlertDoctor"'),"c","t",cl))()
local n=0 local function ok(c,w) assert(c,w) n=n+1 end
local function go(i) clock=clock+5000 got=nil use[i]({source=1,item={id=9}}) end
pos={[1]=0,[2]=500} hp={100,50} core={[0]=50,[1]=50} bag=5 go"bandage" ok(got==1 and bag==4 and hp[1]==150 and core[0]==100,"self, not the far player; bar and core")
pos[2]=1 hp[1]=100 core[0]=100 go"bandage" ok(got==1 and bag==3,"self first when hurt")
hp[1]=200 core[0]=100 go"bandage" ok(got==2 and bag==2,"friend when I am fine")
hp[2]=200 go"bandage" ok(got==1 and bag==1,"nobody hurt: self")
use.bandage{source=1,item={id=9}} ok(bag==1,"double click costs one")
sv.H["vorp_medic:Server:HealTarget"](999,2) ok(bag==1,"made-up answer ignored")
go"syringe" ok(not revived and bag==1,"nobody dead") pos[2]=80 dead[2]=true go"syringe" ok(not revived and bag==1,"dead but far") pos[2]=1 go"syringe" ok(revived and bag==0,"revive")
print(n.." bandage checks passed")
