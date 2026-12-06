-- Test the actual click/update/keyboard handlers with a simulated clock and skin.
local rawDofile=dofile;dofile=function(s)return rawDofile((s:gsub('\\','/'))) end
local rawOpen=io.open;io.open=function(s,m)return rawOpen((s:gsub('\\','/')),m) end
local ms=0;os.clock=function()return ms/1000 end
local vars={['@']='@Resources/',ResumeGame='0',AutoSave='0',ThinkPose='0',FootTap='0',Animation='0',UseAnimate='0',LevelFile='DavidWSkinner Sasquatch I.sok'}
local opts={};SKIN={GetVariable=function(_,k)return vars[k] end,GetMeter=function()return {GetW=function()return 80 end}end,GetMeasure=function()return {GetValue=function()return 0 end}end}
function SKIN:Bang(c,m,k,v) if c=='!SetOption' then opts[m]=opts[m] or {};opts[m][k]=v elseif c=='!SetVariable' then vars[m]=k end end
local G=dofile('@Resources/Scripts/Game.lua');dofile('@Resources/Scripts/RainSoko.lua');Initialize();Ready();SetFocus(true)
local function up(fn,key,value)for i=1,100 do local n,v=debug.getupvalue(fn,i);if not n then break end;if n==key then if value~=nil then debug.setupvalue(fn,i,value) end;return v end end;error(key)end
local function board(rows)local b=G.start({rows=rows});assert(not b.outcome);up(ClickBoard,'a',b);up(ClickBoard,'fit').apply();return b end
local function click(b,x,y)local tile=up(ClickBoard,'tile');ClickBoard(up(ClickBoard,'fit').boardLeft+(x-.5)*tile,up(ClickBoard,'boardTop')+(y-.5)*tile)end
local function selected()return up(ClickBoard,'selectedBox')end
local b=board({'#########','#--#----#','#-@$-$.-#','#--#--.-#','#########'})
local near=3*b.w-b.w+4;local far=3*b.w-b.w+6
assert(G.canReachBox(b,near) and not G.canReachBox(b,far))
click(b,6,3);assert(selected()==far);ms=999;Update();assert(selected()==far);ms=1000;Update();assert(selected()==nil)
click(b,6,3);ms=1500;click(b,4,3);assert(selected()==near);ms=2200;Update();assert(selected()==near);click(b,4,3);assert(selected()==nil)
-- Open board: both boxes reachable; push a different box using the keyboard.
b=board({'#########','#-------#','#-@$-$--#','#-----..#','#########'})
click(b,6,3);assert(selected()==far);for i=1,3 do Update() end;KeyDown('Right');KeyUp('Right');assert(b.b[near+1] and selected()==nil)
-- Moving the selected box itself preserves the mark at its new position.
Restart();for i=1,3 do Update() end
b=board({'#########','#-------#','#-@$-$--#','#-----..#','#########'})
click(b,4,3);assert(selected()==near);for i=1,3 do Update() end;KeyDown('Right');KeyUp('Right');assert(b.b[near+1] and selected()==near+1)
print('PASS: unreachable highlight duration, replacement selection, toggling, keyboard deselection and selected-box movement')

