-- The real knife.lua in a pretend game: where it seats you, and whole rounds with the clips it plays.
local P="E:/VORPCore-Fivem/server-data/resources/[addons]/sb_parlour/"
local M={__sub=function(a,b) return setmetatable({x=a.x-b.x,y=a.y-b.y,z=a.z-b.z},getmetatable(a)) end,__len=function(a) return math.sqrt(a.x^2+a.y^2+a.z^2) end}
function vector3(x,y,z) return setmetatable({x=x,y=y,z=z},M) end vector4=vector3 joaat=function(s) return s end
local ev,ms,clips,ui,sent,key,stand={},0,{},{},{},nil,nil
RegisterNetEvent=function(k,f) ev[k]=f end RegisterCommand=function() end
local O,sit={},{}
GetEntityCoords=function(o) if o=="me" then return vector3(0,-1.3,1) end return O[o].c end GetEntityModel=function(o) return O[o].m end
GetEntityHeading=function(o) return O[o].h or 0 end
GetModelDimensions=function(m) local d=({p_table01x={.6,.6,.8},long={1.6,.5,.8},low={.5,.5,.4},p_tablepoker01x={.7,.7,.8}})[m] or {.25,.25,1} return vector3(-d[1],-d[2],0),vector3(d[1],d[2],d[3]) end
GetGamePool=function() local t={} for i in ipairs(O) do t[#t+1]=i end return t end GetClosestObjectOfType=function() return 0 end
Sitting=function(s) return sit.on and math.abs(s.x-sit.x)+math.abs(s.y-sit.y)<.3 end
Yes=function(v) return v==true or v==1 end Say=function() end Tip=function(m) ui[#ui+1]={action="tip",m=m} end HoldControls=function() end StandUp=function() stand=true end
Load=function() return true end Ui=function(t) ui[#ui+1]=t end FaceTo=function() return 0 end
GetGameTimer=function() return ms end Wait=function(n) ms=ms+math.max(n,10) end
GetAnimDuration=function() return .4 end
TaskPlayAnimAdvanced=function(_,_,n,x,y,z,_,_,h,...) assert(select("#",...)==8) clips[#clips+1]={n=n,t=ms,x=x,y=y,z=z,h=h} end
IsRawKeyPressed=function(k) return key and key(k) or false end IsEntityDead=function() return false end
GetShapeTestResult=function() return 2,false end PlayerPedId=function() return "me" end
TriggerServerEvent=function(k,...) sent[#sent+1]={k,...} if ev.server then ev.server(k,...) end end
GetWorldPositionOfEntityBone=function() return vector3(0,0,.8) end Citizen={InvokeNative=function() end} GetEntityHealth=function() return 100 end GetResourceKvpInt=function() return 0 end GetSoundId=function() return 1 end
setmetatable(_G,{__index=function(_,k) if type(k)=="string" and k:match("^[A-Z]%l") and k~="Config" and k~="Knife" then return function() return 1 end end end})
for _,f in ipairs{"config.lua","furniture.lua","client/knife.lua"} do dofile(P..f) end
local n=0 local function ok(c,w) if not c then error("FAIL "..w,2) end n=n+1 end
Config.Saloons={t={label="T",at=vector3(0,0,0)}} Config.Tables[#Config.Tables+1]="long"
dofile(P.."client/knife.lua")
-- the seat
for _,turn in ipairs{0,30,90,200} do for a=0,350,10 do for _,d in ipairs{.9,1.2,1.6} do
  O={{m="p_table01x",c=vector3(5,5,0),h=turn}} local r=math.rad(a) local s=Knife.find(vector3(5+math.cos(r)*d,5+math.sin(r)*d,1))
  ok(s,"found "..turn.." "..a.." "..d)
  local f=math.sqrt((s.x-5)^2+(s.y-5)^2) ok(math.abs(f-1.02)<.01,"belly .42 from the edge: "..f)
  local h=math.rad(s.h) ok(math.abs((5-s.x)/f+math.sin(h))<.01 and math.abs((5-s.y)/f-math.cos(h))<.01,"facing the table")
  local hx,hy=s.o.x+math.sin(h)*.34-math.cos(h)*.1,s.o.y-math.cos(h)*.34-math.sin(h)*.1 ok(math.sqrt((hx-5)^2+(hy-5)^2)<.45,"hand on the wood")
end end end
O={{m="long",c=vector3(0,0,0)}} local s=Knife.find(vector3(1.2,-1.1,1)) ok(math.abs(s.x-1)<.01 and s.h==0,"long table: sits where you stand")
O={{m="p_table01x",c=vector3(0,0,0)}} sit={on=true,x=0,y=-1.02} s=Knife.find(vector3(.2,-1.1,1)) ok(not s or math.abs(s.y+1.02)>.5,"taken side is not offered") sit={}
ok(not Knife.find(vector3(0,-1.1,5)),"not from upstairs") ok(not Knife.find(vector3(0,-4,1)),"not from afar")
Config.CardTables={vector3(0,0,0)} ok(not Knife.find(vector3(0,-1.1,1)),"card table left alone") Config.CardTables={}
-- whole rounds
O[2]={m="p_chair06x",c=vector3(0,-.9,0)}
local function game(level,how,quit)
  clips,ui,sent,stand={},{},{},nil local l=Config.Levels[level] local keys,m,done,cuts={},0,0,0
  for i=1,l.stabs+3 do keys[i]=i%4+1 end
  ev.server=function(k,a) if k=="sb_parlour:knife" then ev["sb_parlour:deal"](keys) elseif k=="sb_parlour:stab" then m=m+1 if a==keys[m] then done=done+1 else cuts=cuts+1 end
    if cuts==3 then ev["sb_parlour:result"](false,-1) elseif done==l.stabs then ev["sb_parlour:result"](true,1) end end end
  local played,asked,state=false,nil,nil
  key=function(k) local last=ui[#ui] local a=last and last.action
    if k==0x47 then return (played and a=="knife" and last.levels ~= nil) or (quit and m>=quit) or false end
    if a=="knife" and k==0x30+level and not played then played=true return true end
    if a=="ask" then if asked~=last then asked=last state={t=ms} end
      local w=how(m+1) if not state.p and w and ms-state.t>=last.ms*w then local c=({W=0x57,A=0x41,S=0x53,D=0x44})[last.key] if k==c then state.p=true return true end end end
    return false end
  Knife.play(Knife.find(vector3(0,-1.1,1))) return done,cuts,m
end
local function count(p) local c=0 for _,v in ipairs(clips) do if v.n:match(p) then c=c+1 end end return c end
for lv,l in ipairs(Config.Levels) do
  local d,c=game(lv,function() return .8 end) ok(d==l.stabs and c==0,l.name.." won "..d.." "..c) ok(stand,"stands up")
  ok(count("^stab_0_to_%d$")+count("^flourish_0")==l.stabs,"one strike a beat") ok(count("^flourish_0")>0,"streak shows off") ok(count("^win_01")==1 and count("^solo_end")==1,"cheers")
  for i=2,#clips do local a=clips[i-1] if a.n:match("^stab_0_to_%d$") and clips[i].n:match("_to_0$") then ok(clips[i].t-a.t<=l.from*.5+60,"the knife never rests") end ok(a.x==clips[1].x and a.y==clips[1].y and a.h==clips[1].h,"one origin") end
  ok(clips[1].n:match("^enter_") and clips[2].n=="idle_to_base_01","walks up and sits")
  d,c=game(lv,function() return nil end) ok(d==0 and c==3 and count("hit_inside")==3 and count("^medium_fail")==1 and count("^lose")==1,l.name.." asleep: three cuts")
  d,c=game(lv,function(i) return i~=3 and i~=6 and .5 end) ok(d==l.stabs and c==2,"two cuts still win")
end
game(1,function() return .5 end,4) ok(stand and count("^win")+count("^lose")==0 and count("exit")==1,"G gets you out of a round") local f for _,x in ipairs(sent) do f=f or x[1]=="sb_parlour:fold" end ok(f,"and folds the bet")
print(n.." checks passed")
