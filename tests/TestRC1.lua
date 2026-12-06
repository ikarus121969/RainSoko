-- Exercise the shipped callbacks with simulated Rainmeter measures and a controllable clock.
local rawOpen,rawDofile=io.open,dofile
local function path(s) return (s:gsub('\\','/')) end
io.open=function(s,m) return rawOpen(path(s),m) end
dofile=function(s) return rawDofile(path(s)) end
local now=1
os.clock=function() return now end
local vars={['@']='@Resources/',Animation='0',UseAnimate='0',ResumeGame='0',AutoSave='0',ThinkPose='0',FootTap='0',CURRENTCONFIG='RainSoko'}
local sep,group='.', '3;0'
local commands,shown,options={},{},{}
SKIN={GetVariable=function(_,k) return vars[k] end,GetMeter=function() return {GetW=function() return 80 end} end}
function SKIN:GetMeasure(name)
 return {GetValue=function() return 0 end,GetStringValue=function() return name=='LocalesThousand' and sep or group end}
end
function SKIN:Bang(command, section, key, value)
 if command=='!SetOption' then
  options[section]=options[section] or {};options[section][key]=tonumber(value) or value
 elseif command=='!ShowMeter' then shown[section]=true
 elseif command=='!HideMeter' then shown[section]=false
 elseif command=='!CommandMeasure' then commands[#commands+1]={section,key}
 elseif command=='!SetVariable' then vars[section]=key end
end
local function inspect(fn,name,value)
 for i=1,100 do
  local key,current=debug.getupvalue(fn,i)
  if not key then break end
  if key==name then
   if value~=nil then debug.setupvalue(fn,i,value) end
   return current
  end
 end
 error('Missing upvalue: '..name)
end
local function commandSeen(section,command)
 for _,entry in ipairs(commands) do if entry[1]==section and entry[2]==command then return true end end
end
local function tick()
 for _=1,4 do Update() end
end
local G=dofile('@Resources/Scripts/Game.lua')
dofile('@Resources/Scripts/RainSoko.lua')
Initialize();Ready();SetFocus(true)
local start=inspect(Next,'start')
local function board() return inspect(Next,'a') end
local function level() return inspect(Next,'idx') end
local function key(direction)
 KeyDown(direction);KeyUp(direction)
 local token=inspect(Finish,'motionToken');if token then Finish(token) end
end
local function custom(rows,index)
 inspect(Next,'levels',{{rows=rows},{rows=rows}})
 start(index or 1);tick()
end

Next(1);assert(level()==2 and not shown.ConfirmPanel)
Next(-1);assert(level()==1 and not shown.ConfirmPanel)
local walking={'########','#------#','#-@$.-##','#------#','########'}
custom(walking)
key('Up');assert(board().moves==1)
local live=board();local history,redo=live.history,live.redo
Next(1);assert(shown.ConfirmPanel and options.ConfirmWarning.Text=='All your progress will be lost.')
ConfirmNo();assert(board()==live and live.history==history and live.redo==redo and live.moves==1)
Next(-1);assert(shown.ConfirmPanel);ConfirmYes();assert(level()==2 and board().moves==0)
start(1);tick()
key('Up');Undo();assert(board().moves==0 and #board().redo==1)
Next(1);assert(level()==2 and not shown.ConfirmPanel)
local won={'#######','#-----#','#-@$.##','#-----#','#######'}
local solved=inspect(Initialize,'solved')
local priorSave=solved.module.save
solved.module.save=function() return true end
custom(won)
key('Right');assert(board().outcome=='Won' and shown.Outcome)
assert(commandSeen('MeasureOutcomeTimer','Execute 1'))
local width=options.OutcomeBar.W
now=now+5;OutcomeFrame();assert(math.abs(options.OutcomeBar.W-width/2)<=1)
now=now+5;OutcomeFrame();assert(not shown.Outcome and commandSeen('MeasureOutcomeTimer','Stop 1'))
OpenDefaultLevels();assert(shown.ConfirmPanel and options.ConfirmWarning.Text=='')
ConfirmNo();Next(1);assert(level()==2 and not shown.ConfirmPanel)
solved.module.save=priorSave

local stuck={'########','#-@-.--#','#-$----#','#------#','########'}
custom(stuck)
key('Down');assert(board().outcome=='Stuck' and shown.Outcome)
Next(1);assert(shown.ConfirmPanel and options.ConfirmWarning.Text=='All your progress will be lost.')
ConfirmNo();assert(board().outcome=='Stuck' and board().pushes==1)

local update=inspect(ConfirmNo,'closeConfirm')
local footer=inspect(update,'layoutFooter')
local display=inspect(footer,'displaySign')
local format=inspect(inspect(display,'displayCounter'),'formatCounter')
assert(format(999)=='999' and format(1234567)=='1.234.567')
sep,group=',','3;2;0';assert(format(1234567)=='12,34,567')
sep,group=' ','3';assert(format(1234567)=='1234 567')
group='0';assert(format(1234567)=='1234567')
local fit=inspect(ClickBoard,'fit')
assert(options.Background.W-2*fit.boardLeft-board().w*inspect(ClickBoard,'tile')<=1)
Tooltip('TipButton0','Show');assert(commandSeen('TipButton0','Show'))
commands={};OpenSettings();assert(commandSeen('TipButton0','Hide'))
commands={};Tooltip('TipButton1','Show');assert(not commandSeen('TipButton1','Show'))
ToggleRoutePreference();assert(options.SettingsRoute.Text=='Box routing: Fewest player moves')
CloseSettings(false);assert(vars.BoxRouteFewestMoves==nil)
OpenSettings();assert(options.SettingsRoute.Text=='Box routing: Fewest pushes')
ToggleRoutePreference();CloseSettings(true);assert(vars.BoxRouteFewestMoves=='1')
OpenSettings();assert(options.SettingsRoute.Text=='Box routing: Fewest player moves')
CloseSettings(false);Tooltip('TipButton1','Show');Tooltip('TipButton1','Hide');assert(commandSeen('TipButton1','Hide'))
print('PASS: navigation and cancel, undo/redo state, both outcomes, linear ten-second countdown, locale grouping, centered board and tooltip dispatch')

-- The reachable free goal, occupied goal and unreachable free goal.
local goalRows={'##########','#--------#','#-@$.-*--#','#-----#.-#','#--------#','##########'}
now=now+1
custom(goalRows)
assert(options.BoxesCount.Text==2 and options.BoxesOnGoalsCount.Text=='1 | 50%')
local progressWidth=options.BoxesOnGoalsSign.W
local progressFont=options.BoxesOnGoalsCount.FontSize
assert(progressFont==options.BoxesCount.FontSize)
assert(options.BoxesOnGoalsLeft.W==options.BoxesOnGoalsRight.W)
assert(options.BoxesOnGoalsLeft.W*2+options.BoxesOnGoalsCenter.W==progressWidth)
assert(options.BoxesOnGoalsLeft.W==math.floor(options.BoxesSign.W*100/420+.5))
assert(math.floor(progressWidth*292/420)-progressFont*.85*#'99 | 100%'>=20)
assert(math.floor(options.BoxesSign.W*292/420)-options.BoxesCount.FontSize*.85>=20)
assert(options.BoxesSign.Y==options.LevelSign.Y and options.BoxesOnGoalsSign.Y==options.LevelSign.Y)
assert(options.Background.W-options.BoxesOnGoalsSign.X-options.BoxesOnGoalsSign.W==options.LevelSign.X)
local goals=G.reachableGoals(board(),24)
assert(goals[25] and not goals[27] and not goals[38])
assert(board().moves==0 and board().b[24] and board().b[27])
local function clickCell(k)
 local size=inspect(ClickBoard,'tile')
 local x=fit.boardLeft+((k-1)%board().w+.5)*size
 local y=inspect(ClickBoard,'boardTop')+(math.floor((k-1)/board().w)+.5)*size
 ClickBoard(x,y)
end
local function yellow(k)
 return options['Tile'..k].ImageName:find('GoalReachable.png',1,true)~=nil
end
clickCell(24);assert(not yellow(25))
OpenSettings();assert(options.SettingsGoals.Text=='Highlight reachable goals: Off')
ToggleReachableGoals();CloseSettings(false);assert(not yellow(25))
OpenSettings();ToggleReachableGoals();CloseSettings(true);assert(vars.ShowReachableGoals=='1')
assert(yellow(25) and not yellow(27) and not yellow(38))
clickCell(24);assert(not yellow(25))
clickCell(24);assert(yellow(25))
tick();key('Right');assert(not yellow(25))
assert(options.BoxesOnGoalsCount.Text=='2 | 100%')
assert(options.BoxesOnGoalsSign.W==progressWidth and options.BoxesOnGoalsCount.FontSize==progressFont)
Undo();assert(options.BoxesOnGoalsCount.Text=='1 | 50%')
Redo();assert(options.BoxesOnGoalsCount.Text=='2 | 100%')
assert(options.BoxesOnGoalsSign.W==progressWidth and options.BoxesOnGoalsCount.FontSize==progressFont)

local movingRows={'##########','#--------#','#-@$-.*--#','#-----#.-#','#--------#','##########'}
custom(movingRows);clickCell(24);assert(yellow(26))
key('Right');assert(board().b[25] and not yellow(26))
assert(options.Object25.ImageName:find('BoxSelected.png',1,true))
clickCell(25);assert(not yellow(26))
clickCell(25);assert(yellow(26))
local previousMoves=board().moves
clickCell(26);assert(not yellow(26) and board().moves==previousMoves and board().b[25])
local f=assert(io.open('@Resources/Graphics/Wooden/GoalReachable.png','rb'));f:close()
print('PASS: reachable free goal highlighting, settings commit/cancel, deselection and first push')
