local dir='@Resources/Scripts/'
local G=dofile(dir..'Game.lua')
local f=assert(io.open(dir..'RainSoko.lua'));local code=f:read('*a');f:close()
local fragment=assert(code:match('(local turnDirections.-)local function resting%('))
local vals={};local set,shown,updates={},{},0
local stub=[[local cfg=function(k,d)return vals[k] or d end
local root='R/';local xy=function(k)return k*48,0 end
local positionMeter=function(...)end
local opt=function(m,k,v) set[#set+1]=v end
local bang=function(...)end
]]
local plan,player=assert(load('return function(vals,set) '..stub..fragment..' return turnPlan,turnPlayer end'))()(vals,set)
local dirs={'Up','Right','Down','Left'};local count=0
for i,a in ipairs(dirs) do for j,b in ipairs(dirs) do
 local t=plan(a,b,false,160)
 if i==j then assert(not t) else
  local n=(j-i)%4==2 and 5 or 3;assert(t.count==n and t.ms==(n==5 and 200 or 120));local z={old=1,new=2,turn=t}
  local base=#set
  for k=0,n do player(z,(k+0.1)*t.ms/(n+1),0.2) end
  assert(#set-base==n+1);assert(set[base+1]=='R/Graphics\\Worker\\'..a..'Stand.png')
  for k=1,n do assert(set[base+1+k]=='R/Graphics\\Worker\\Turns\\'..a..b..k..'.png') end
  count=count+1
 end
end end
assert(plan('Up','Right',true,200).ms==90);assert(plan('Up','Down',true,200).ms==150);vals.PushTurnScale=1;assert(plan('Up','Right',true,200).ms==120);vals.PushTurnScale=nil
vals.TurnAnimation=0;assert(not plan('Up','Down',false,160));vals.TurnAnimation=1
local rows={'##############','#------------#','#------------#','#-@$---------#','#------------#','#------------#','#----------.-#','#------------#','##############'}
local cases={{'A',{'Up','Right','Right','Right','Right','Right','Right'}},{'B',{'Up','Right','Left','Right','Right','Down','Down','Left'}},{'C',nil,51},{'D',nil,51},{'E',nil,79},{'F',nil,79},{'G',{'Up','Right','Right','Right','Right','Right','Right'}},{'H',{'Up','Right','Right','Right','Right','Right','Right'}}}
for _,c in ipairs(cases) do local a=G.start({rows=rows});local steps=c[2];if not steps then local box=next(a.b);steps=G.mouseRoute(a,c[3],box) end;assert(steps and #steps>0);for _,d in ipairs(steps) do assert(G.step(a,d),c[1]..' '..d) end;print(c[1],a.moves,a.pushes) end
print('All '..count..' directional transition paths, 44 image references, disable option and 8 movement routes passed.')

