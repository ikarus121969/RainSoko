local G,levels,a,idx,root,tile,boardTop,path,capacity
local solved={}
local fit={goalHighlights={},preferred=48,scale=1,chrome=1,area=nil,lastCheck=0}
local redrawMode, redrawDepth, redrawPending = 1, 0, false
local flushRedraw
local function clock() return os.clock()*1000 end
local function bang(...)
 if select(1,...)=='!Redraw' and redrawMode>0 and redrawDepth>0 then
  redrawPending=true;return
 end
 SKIN:Bang(...)
end
flushRedraw=function()
 if not redrawPending then return end
 redrawPending=false
 local depth=redrawDepth;redrawDepth=0;bang('!Redraw');redrawDepth=depth
end
local function beginDraw() redrawDepth=redrawDepth+1 end
local function endDraw()
 redrawDepth=redrawDepth-1
 if redrawDepth==0 and redrawMode==1 then flushRedraw() end
end
local function opt(m,k,v) bang('!SetOption',m,k,tostring(v)) end
local function status(s) opt('Status','Text',s) end
local anim, pose, queued, ready, route, selectedBox
local selectionExpires -- deadline in milliseconds for an unreachable selection
local move
local continuousTimer, continuousToken, lastMotionTimer
local continuousTicks,continuousLimit=0,512
local carryTime=0
local positionCache={}
-- Rainmeter includes the Y position of hidden meters in window sizing.
local function hideMeter(m)
 bang('!HideMeter',m)
 opt(m,'Y',0)
 positionCache[m]=nil
 bang('!UpdateMeter',m)
end
local showBoxPath,settingsPending,confirmPending,pathVisible,pathSignature,pathTarget
local refreshBoxPath
local settingsDraft, resumeSettings, layoutSettings, pauseSettings
local ui={page="settings"}
local resizeBoard
local confirmAction, confirmPayload, confirmMessage, layoutConfirm
local start, autosave, importStatus, replaceLevels, loadDefaultLevels, saveCollection
local confirmKeys
local confirmClickGuard=0
local held = {}
local focused, keyboardActive = false, nil
local activeClip, tapArmed, tapPending, armTap
local timerSerial, motionToken, poseToken, tapToken = 0
local cooldown, idlePending, idleArmed = 0, false, false
local footerDirty = false
local notice,noticeUntil
local outcomeUntil
local outcomeX,outcomeY
local outcomeDuration=10000
-- Both outcome PNGs have a 24 px corner radius at 2x resolution.
local outcomeWidth,outcomeRadius=410,12
local outcomeInset=3 -- transparent image margin at display scale
local outcomeIcon, outcomeClip
local function hideOutcome()
 if fit.outcomeTimer then bang('!CommandMeasure','MeasureOutcomeTimer','Stop 1');fit.outcomeTimer=false end
 hideMeter('Outcome');hideMeter('OutcomeBar')
 if outcomeClip then bang('!CommandMeasure',outcomeClip,'End');outcomeClip=nil end
 if outcomeIcon then hideMeter(outcomeIcon);outcomeIcon=nil end
end
local function showOutcomeIcon(kind)
 local suffix=kind=='Won' and 'Win' or 'Deadlock'
 local meter,measure='OutcomeIcon'..suffix,'AnimateOutcome'..suffix
 if outcomeIcon~=meter then
  if outcomeClip then bang('!CommandMeasure',outcomeClip,'End');outcomeClip=nil end
  if outcomeIcon then hideMeter(outcomeIcon) end
  outcomeIcon=meter
  opt(meter,'ImageName',root..'Graphics\\Interface\\Outcome'..(kind=='Won' and 'Clap' or 'Cry')..'.png')
  bang('!ShowMeter',meter)
 end
 opt(meter,'X',outcomeX+outcomeWidth-fit.px(62));opt(meter,'Y',outcomeY+fit.px(10));opt(meter,'W',math.max(1,fit.px(48)));opt(meter,'H',math.max(1,fit.px(48)))
 bang('!UpdateMeter',meter)
 if not outcomeClip and SKIN:GetVariable('UseAnimate')~='0' then
  local m=SKIN:GetMeasure(measure)
  if m and (tonumber(m:GetValue()) or 0)>0 then outcomeClip=measure;bang('!CommandMeasure',measure,'Start') end
 end
end
local function updateOutcomeBar()
 if not outcomeUntil or not outcomeX then return end
 local remaining=math.max(0,math.min(1,(outcomeUntil-clock())/outcomeDuration))
 local w=math.floor((outcomeWidth-fit.px(2*outcomeInset+3*outcomeRadius))*remaining+0.5)
 if w==0 then hideMeter('OutcomeBar');return end
 opt('OutcomeBar','X',outcomeX+fit.px(outcomeInset+math.floor(1.5*outcomeRadius)));opt('OutcomeBar','Y',outcomeY+fit.px(88))
 opt('OutcomeBar','W',w);opt('OutcomeBar','H',math.max(1,fit.px(4)));opt('OutcomeBar','SolidColor',a.outcome=='Won' and '67,134,76,255' or '184,64,54,255')
 bang('!ShowMeter','OutcomeBar');bang('!UpdateMeter','OutcomeBar')
end
local importPending = false
local pickerRequest
local pickerSerial=0
local defaultLevelFile='DavidWSkinner Sasquatch I.sok'
local badgeWidth,badgeHeight,badgeInset,badgeGap
local headerHeight,wordmarkWidth=66,280
local logoHeight,logoWidth=headerHeight,wordmarkWidth
local headerOffset
local workArea,validLevels
local logoGap=30
local frame=8
local logoTop=frame+logoGap
local headerInset=10
local headerSpacing=20
function fit.px(n) return math.floor(n*fit.chrome+.5) end
function fit.footer() return math.max(1,fit.px(32)) end
function fit.badgeTile(n) return math.max(n,fit.px(32)) end
local buttonSpan,secondRowOffset,openPadding=564,40,12
local function strip(m,x,y,w,h)
 opt(m,"X",x);opt(m,"Y",y);opt(m,"W",w);opt(m,"H",h);bang("!UpdateMeter",m)
end
local function boxBadgeWidth() return math.max(48,badgeWidth) end
-- The inner panel spans 292 of 420 pixels. Allow 0.85 px per Consolas
-- character per point, plus at least 10 px of padding on either side.
local function boxBadgeFont()
 local innerWidth=math.floor(boxBadgeWidth()*292/420)
 return math.max(1,math.min(math.floor(fit.badgeTile(tile)*0.32),math.floor((innerWidth-20)/(0.85*fit.boxDigits))))
end
local function progressBadgeWidth()
 local characters=math.max(2,fit.boxDigits)+#' | 100%'
 local innerWidth=20+math.ceil(0.85*boxBadgeFont()*characters)
 return math.max(boxBadgeWidth(),math.ceil(innerWidth*420/292))
end
local function skinWidth()
 local headerWidth=2*headerInset+logoWidth+headerSpacing+math.floor(buttonSpan*fit.scale+.5)
 local badgesWidth=2*badgeInset+3*badgeWidth+boxBadgeWidth()+progressBadgeWidth()+4*badgeGap
 return math.max(headerWidth,badgesWidth,a.w*tile,fit.px(604)-2*frame)+2*frame
end
function fit.height() return boardTop+a.h*tile+fit.footer()+frame end
local function logoLayout()
 fit.boardLeft=math.floor((skinWidth()-a.w*tile)/2)
 headerOffset=logoTop+logoHeight+logoGap+frame+fit.px(30)-fit.px(12)
 boardTop=headerOffset+math.max(fit.px(78),fit.px(12)+badgeHeight+fit.px(24))
end
local function defer() cooldown=2 end

local function boardStatus()
 if not anim and a.outcome=='Won' then return 'Level completed!' end
 if not anim and a.outcome=='Stuck' then return 'Deadlock: a box cannot reach a goal' end
 if keyboardActive then return 'Keyboard active' end
 return 'Click the skin to use the arrow keys'
end
local function formatCounter(value)
 local digits=tostring(value)
 if value<1000 then return digits end
 local separator=SKIN:GetMeasure('LocalesThousand')
 local grouping=SKIN:GetMeasure('LocalesGrouping')
 local sep=separator and separator:GetStringValue() or ''
 local pattern=grouping and grouping:GetStringValue() or ''
 if sep=='' or not pattern:match('^[0-9;]+$') then return digits end
 local groups={}
 for size in pattern:gmatch('%d+') do groups[#groups+1]=tonumber(size) end
 local parts, i, previous={},1,nil
 while #digits>0 do
  local size=groups[i]
  if size==0 then size=previous else i=i+1 end
  if not size or size>=#digits then table.insert(parts,1,digits);break end
  table.insert(parts,1,digits:sub(-size));digits=digits:sub(1,-size-1);previous=size
 end
 return table.concat(parts,sep)
end
local function displayCounter(meter,value,fontSize)
 local text=type(value)=='number' and formatCounter(value) or value
 -- Count UTF-8 characters so a narrow no-break separator is treated as one glyph.
 local _,length=text:gsub('[^\128-\191]','')
 opt(meter,'Text',text)
 opt(meter,'FontSize',fontSize or math.max(1,math.floor(fit.badgeTile(tile)*math.min(0.32,1.10/length))))
 bang('!UpdateMeter',meter)
end
local function displaySign(sign,number,x,y,value,width,fontSize)
 width=width or badgeWidth
 opt(sign,'X',x);opt(sign,'Y',y)
 opt(sign,'W',width);opt(sign,'H',badgeHeight)
 opt(number,'X',x+width/2)
 opt(number,'Y',y+math.floor(badgeHeight*(210/336)+0.5))
 bang('!UpdateMeter',sign)
 displayCounter(number,value,fontSize)
end
local function boxCounts()
 local total,onGoals=0,0
 for k in pairs(a.b) do
  total=total+1
  if a.goals[k] then onGoals=onGoals+1 end
 end
 local percent=total>0 and math.floor(100*onGoals/total) or 0
 return total,formatCounter(onGoals)..' | '..percent..'%'
end
function solved.bind()
 solved.key=solved.module.key(levels);solved.ids=solved.db[solved.key] or {};solved.db[solved.key]=solved.ids
end
function solved.count()
 local n=0;for i=1,#levels do if solved.ids[i] then n=n+1 end end;return n
end
function solved.record()
 if not solved.ids or a.outcome~='Won' or solved.ids[idx] then return end
 solved.ids[idx]=true
 if not solved.module.save(solved.file,solved.db) then
  solved.ids[idx]=nil
  bang('!Log','[RainSoko] Could not save solved level history','Error')
 end
end
function solved.clear()
 local old=solved.ids;solved.ids={};solved.db[solved.key]=solved.ids
 if not solved.module.save(solved.file,solved.db) then solved.ids=old;solved.db[solved.key]=old;return false end
 return true
end
local function layoutFooter()
 local info=SKIN:GetMeter('Info')
 local badgesWidth=3*badgeWidth+2*badgeGap
 local width=skinWidth()
 local height=fit.height()
 local half=math.floor(width/2)
 local cap=math.max(1,half-8-frame)
 local infoWidth=math.max(1,math.min(cap,info and info:GetW() or cap))
 opt('Info','ClipStringW',cap);bang('!UpdateMeter','Info')
 bang('!UpdateMeter','FooterDivider1')
 local statusX=frame+8+infoWidth+17
 local version=SKIN:GetMeter('VersionText')
 local versionWidth=version and version:GetW() or 0
 if versionWidth<=0 then versionWidth=65 end
 local dividerX=width-frame-8-versionWidth-9
 opt('FooterDivider2','X',dividerX);bang('!UpdateMeter','FooterDivider2')
 opt('Status','ClipStringW',math.max(1,dividerX-8-statusX));bang('!UpdateMeter','Status')
 opt('VersionText','X',width-frame-8);bang('!UpdateMeter','VersionText')
 local badgeX=frame+badgeInset
 local buttons={Button0=8,ButtonChoose=74,Button1=156,Button2=236,Button3=302,ButtonRedo=368,Button4=448,Button5=514}
 local widths={ButtonChoose=74}
 local iconSizes={Button0=17,Button1=17,Button4=17,Button5=17}
 local sc=fit.scale
 local buttonFontSize=math.max(1,math.floor(110*sc+.5)/10)
 local buttonHeight=math.max(1,math.floor(26*sc+.5))
 local right=width-frame-headerInset
 local function placeButton(m,left,top,w)
  opt(m,'X',left+w/2);opt(m,'Y',top+buttonHeight/2)
  local fontSize=iconSizes[m] and buttonFontSize*iconSizes[m]/11 or buttonFontSize
  opt(m,'W',w);opt(m,'H',buttonHeight);opt(m,'FontSize',fontSize);bang('!UpdateMeter',m)
 end
 for m,x in pairs(buttons) do
  local w=math.max(1,math.floor((widths[m] or 58)*sc+.5))
  placeButton(m,right-math.floor((572-x)*sc+.5),logoTop,w)
 end
 local bottom=logoTop+math.floor(secondRowOffset*sc+.5)
 local gap=math.max(1,math.floor(8*sc+.5))
 -- Widths at 11 pt include headroom for Segoe UI Semibold glyph advances.
 local openWidth=math.ceil(104*buttonFontSize/11)+2*openPadding
 local defaultWidth=math.ceil(157*buttonFontSize/11)+2*openPadding
 local settingsWidth=math.ceil(70*buttonFontSize/11)+20
 placeButton('ButtonDefault',right-defaultWidth,bottom,defaultWidth)
 placeButton('Button6',right-defaultWidth-gap-openWidth,bottom,openWidth)
 placeButton('ButtonSettings',right-defaultWidth-openWidth-2*gap-settingsWidth,bottom,settingsWidth)
 opt('Logo','X',frame+headerInset);opt('Logo','Y',logoTop+logoHeight/2)
 opt('Logo','W',logoWidth);opt('Logo','H',logoHeight);opt('Logo','FontSize',4*buttonFontSize)
 opt('Logo','InlineSetting2',string.format('Shadow | %.2f | %.2f | %.2f | 22,51,78,130',2.5*sc,3*sc,3.8*sc))
 bang('!UpdateMeter','Logo')
 strip('FrameTop',0,0,width,frame)
 strip('FrameBottom',0,height-frame,width,frame)
 strip('FrameLeft',0,frame,frame,height-2*frame)
 strip('FrameRight',width-frame,frame,frame,height-2*frame)
 strip('HeaderWall',frame+fit.px(10),logoTop+logoHeight+logoGap,width-2*(frame+fit.px(10)),frame)
 local badgeStep=badgeWidth+badgeGap
 displaySign('LevelSign','LevelNumber',badgeX,headerOffset+fit.px(12),idx)
 displaySign('MovesSign','MoveCount',badgeX+badgeStep,headerOffset+fit.px(12),a.moves)
 displaySign('PushesSign','PushCount',badgeX+2*badgeStep,headerOffset+fit.px(12),a.pushes)
 local boxWidth,progressWidth,fontSize=boxBadgeWidth(),progressBadgeWidth(),boxBadgeFont()
 local rightBadgeX=width-badgeX-progressWidth
 local total,progress=boxCounts()
 displaySign('BoxesSign','BoxesCount',rightBadgeX-boxWidth-badgeGap,headerOffset+fit.px(12),total,boxWidth,fontSize)
 local badgeY=headerOffset+fit.px(12)
 displaySign('BoxesOnGoalsSign','BoxesOnGoalsCount',rightBadgeX,badgeY,progress,progressWidth,fontSize)
 -- Keep the frame caps at the same scale as Boxes and widen its middle strip.
 local cap=math.max(1,math.floor(boxWidth*100/420+.5))
 local middle=progressWidth-2*cap
 strip('BoxesOnGoalsLeft',rightBadgeX,badgeY,cap,badgeHeight)
 strip('BoxesOnGoalsCenter',rightBadgeX+cap,badgeY,middle,badgeHeight)
 strip('BoxesOnGoalsRight',rightBadgeX+cap+middle,badgeY,cap,badgeHeight)
 opt('BoxesOnGoalsTitle','X',rightBadgeX+progressWidth/2)
 opt('BoxesOnGoalsTitle','Y',badgeY+math.floor(badgeHeight*69/336+.5))
 opt('BoxesOnGoalsTitle','FontSize',math.max(1,badgeHeight*50/336*0.75))
 bang('!UpdateMeter','BoxesOnGoalsTitle')
 opt('SolvedNotice','FontSize',math.max(1,fit.px(11)));opt('SolvedNotice','ClipString',2);opt('SolvedNotice','ClipStringW',math.max(1,width-2*frame));opt('SolvedNotice','X',math.max(fit.px(78),badgeX+math.floor(badgesWidth/2)));opt('SolvedNotice','Y',headerOffset+fit.px(12)+badgeHeight+fit.px(3))
 bang(solved.ids and solved.ids[idx] and SKIN:GetVariable('ShowSolvedLevelNotice')~='0' and '!ShowMeter' or '!HideMeter','SolvedNotice');bang('!UpdateMeter','SolvedNotice')
 opt('Background','W',width);opt('Background','H',height);bang('!UpdateMeter','Background')
 opt('FooterBand','X',frame);opt('FooterBand','W',width-2*frame);bang('!UpdateMeter','FooterBand')
 if a.outcome and not anim and not settingsPending and not confirmPending and outcomeUntil~=false then
  if not outcomeUntil then outcomeUntil=clock()+outcomeDuration end
  if not fit.outcomeTimer then fit.outcomeTimer=true;bang('!CommandMeasure','MeasureOutcomeTimer','Execute 1') end
  outcomeWidth=fit.px(410);outcomeX=math.floor((width-outcomeWidth)/2);outcomeY=math.floor((height-fit.px(112))/2)
  opt('Outcome','W',outcomeWidth);opt('Outcome','H',fit.px(112))
  opt('Outcome','X',outcomeX);opt('Outcome','Y',outcomeY)
  opt('Outcome','ImageName',root..'Graphics\\Interface\\'..a.outcome..'.png')
  bang('!ShowMeter','Outcome');bang('!UpdateMeter','Outcome');showOutcomeIcon(a.outcome);updateOutcomeBar()
 else
  hideOutcome()
 end
end
function DismissOutcome()
 if confirmPending then return end
 if not outcomeUntil then return end
 outcomeUntil=false
 hideOutcome();bang('!Redraw')
end
function OutcomeFrame()
 if not fit.outcomeTimer or not outcomeUntil then return end
 if clock()>=outcomeUntil then DismissOutcome();return end
 updateOutcomeBar();bang('!Redraw')
end
local function collectionFilename(source, original)
 local filename=(original or source):match('[^/\\]+$') or ''
 if not original and filename:match('^ImportedLevels%-%d+%-%d+%-%d+%.txt$') then
  return 'Imported level set'
 end
 return filename
end
local function updateFooter(message)
 local y=fit.height()-fit.footer()-frame
 opt('FooterBand','Y',y);opt('FooterBand','H',fit.footer())
 for _,m in ipairs({'VersionText','Info','Status'}) do opt(m,'Y',y+fit.px(7));opt(m,'FontSize',math.max(1,fit.px(11))) end;for _,m in ipairs({'FooterDivider1','FooterDivider2'}) do opt(m,'Y',y+fit.px(8));opt(m,'H',math.max(1,fit.px(15))) end
 opt('Info','Text',collectionFilename(path,fit.collectionName))
 status(message or notice or boardStatus())
 bang('!UpdateMeter','Info');bang('!UpdateMeter','FooterDivider1');bang('!UpdateMeter','Status')
 layoutFooter()
 -- Lua bangs take effect after control returns to Rainmeter. Recheck the
 -- measured text widths on the next skin update.
 footerDirty=true
end
local function showNotice(message)
 notice,noticeUntil=message,os.time()+4
 updateFooter(message);bang('!Redraw')
end
local function outsideCells(board)
 local outside, queue={},{}
 local function add(k)
  if board.c[k]=='outside' and not outside[k] then
   outside[k]=true;queue[#queue+1]=k
  end
 end
 for x=1,board.w do add(x);add((board.h-1)*board.w+x) end
 for y=0,board.h-1 do add(y*board.w+1);add((y+1)*board.w) end
 local i=1
 while queue[i] do
  for _,k in ipairs(G.neighbors(board,queue[i])) do add(k) end
  i=i+1
 end
 return outside
end
local function isInterior(board,k,column,outside)
 local w=board.w
 return k>w and k<=w*(board.h-1) and column>0 and column<w-1
    and not (outside[k-w-1] or outside[k-w] or outside[k-w+1]
      or outside[k-1] or outside[k+1]
      or outside[k+w-1] or outside[k+w] or outside[k+w+1])
end
local function outerWallMask(w,k,column,inside)
 local north,south=inside[k-w],inside[k+w]
 local west,east=column>0 and inside[k-1],column<w-1 and inside[k+1]
 -- A shared edge takes two quadrants (half a tile); a diagonal alone
 -- takes one and joins the two neighboring wall bands at the corner.
 local nw=north or west or (column>0 and inside[k-w-1])
 local ne=north or east or (column<w-1 and inside[k-w+1])
 local se=south or east or (column<w-1 and inside[k+w+1])
 local sw=south or west or (column>0 and inside[k+w-1])
 return (nw and 1 or 0)+(ne and 2 or 0)+(se and 4 or 0)+(sw and 8 or 0)
end
local function interiorCells(board)
 local outside=outsideCells(board)
 local inside={}
 for k,c in ipairs(board.c) do
  inside[k]=c=='floor' or (c=='wall' and isInterior(board,k,(k-1)%board.w,outside))
 end
 return inside
end
local placedBoardMeters={}
local function boardTile(m,name,x,y)
 if not name then
  if placedBoardMeters[m] then hideMeter(m);placedBoardMeters[m]=nil end
  return
 end
 placedBoardMeters[m]=true
 opt(m,'X',x);opt(m,'Y',y);opt(m,'W',tile);opt(m,'H',tile)
 opt(m,'ImageName',root..'Graphics\\Wooden\\'..name..'.png')
 bang('!ShowMeter',m)
end
local function boxImage(k)
 local name=a.goals[k] and 'BoxOnGoal' or 'Box'
 if a.outcome=='Stuck' then
  if a.deadlockBox==k then return name..'Deadlock' end
  if a.frozen[k] then return name..'Frozen' end
 end
 if selectedBox==k then return name..'Selected' end
 return name
end
local renderedCells=0
local function render()
 local w=a.w
 local inside=interiorCells(a)
 for k=1,math.max(renderedCells,a.w*a.h) do
  local column=(k-1)%w
  local x,y=fit.boardLeft+column*tile,boardTop+math.floor((k-1)/w)*tile
  local ground,object
  if a.c[k]=='wall' then
   local mask=not inside[k] and outerWallMask(w,k,column,inside) or 0
   object=inside[k] and 'WallFull' or (mask>0 and 'OuterWall'..mask or nil)
  elseif a.c[k]=='floor' then
   ground=a.goals[k] and (fit.goalHighlights[k] and 'GoalReachable' or 'Goal') or 'Floor'
   if a.b[k] then object=boxImage(k) end
  end
  boardTile('Tile'..k,ground,x,y)
  boardTile('Object'..k,object,x,y)
 end
 renderedCells=a.w*a.h
 updateFooter();bang('!UpdateMeter','*');bang('!Redraw')
end
local function cfg(k,default) return tonumber(SKIN:GetVariable(k)) or default end
local function timer(m,cmd) bang('!CommandMeasure',m,cmd) end
local function xy(k) return fit.boardLeft+((k-1)%a.w)*tile,boardTop+math.floor((k-1)/a.w)*tile end
local function boardImage(m,img,x,y)
 boardTile(m,img,math.floor(x+0.5),math.floor(y+0.5));bang('!UpdateMeter',m)
end
local function image(m,img,x,y)
 opt(m,'X',math.floor(x+0.5));opt(m,'Y',math.floor(y+0.5));opt(m,'W',tile);opt(m,'H',tile);opt(m,'ImageName',root..'Graphics\\Wooden\\'..img..'.png');bang('!ShowMeter',m);bang('!UpdateMeter',m)
end
local function updateGoalHighlights()
 local previous=fit.goalHighlights
 local marks=fit.goalSelectionActive and selectedBox and cfg('ShowReachableGoals',0)==1
  and G.reachableGoals(a,selectedBox) or {}
 fit.goalHighlights=marks
 for k in pairs(previous) do
  if not marks[k] then local x,y=xy(k);boardImage('Tile'..k,'Goal',x,y) end
 end
 for k in pairs(marks) do
  if not previous[k] then local x,y=xy(k);boardImage('Tile'..k,'GoalReachable',x,y) end
 end
 return next(previous)~=nil or next(marks)~=nil
end
-- Draw only the remaining push segments, beneath boxes and player.
refreshBoxPath=function(deferRedraw)
 local points=showBoxPath and route and route.points
 if not points or #points<2 then
  if pathVisible then hideMeter('BoxPath');hideMeter('BoxPathTarget');if not deferRedraw then bang('!Redraw') end end
  pathVisible=false;pathSignature=nil;pathTarget=nil;return
 end
 local signature=table.concat(points,',')
 if pathVisible and signature==pathSignature then return end

 local coords={}
 for i,k in ipairs(points) do local x,y=xy(k);coords[i]={x+tile/2,y+tile/2} end
 local function pair(x,y) return string.format('%.3f,%.3f',x,y) end
 local parts={pair(coords[1][1],coords[1][2])}
 for i=2,#coords-1 do
  local a,b,c=coords[i-1],coords[i],coords[i+1]
  local dx,dy=b[1]-a[1],b[2]-a[2];local ex,ey=c[1]-b[1],c[2]-b[2]
  local l,m=math.sqrt(dx*dx+dy*dy),math.sqrt(ex*ex+ey*ey)
  if l>0 and m>0 and dx*ey-dy*ex~=0 then
   local r=math.min(tile*0.2,l/2,m/2)
   local x,y=b[1]-dx*r/l,b[2]-dy*r/l;local u,v=b[1]+ex*r/m,b[2]+ey*r/m
   parts[#parts+1]='LineTo '..pair(x,y)
   -- Sample a quadratic Bezier for compatibility with existing Shape paths.
   for j=1,8 do local t=j/8;local q=1-t;parts[#parts+1]='LineTo '..pair(q*q*x+2*q*t*b[1]+t*t*u,q*q*y+2*q*t*b[2]+t*t*v) end
  else parts[#parts+1]='LineTo '..pair(b[1],b[2]) end
 end
 local last=coords[#coords];parts[#parts+1]='LineTo '..pair(last[1],last[2])
 opt('BoxPath','RouteGeometry',table.concat(parts,' | '))
 opt('BoxPath','Shape','Path RouteGeometry | StrokeWidth 4 | Stroke Color 139,32,32,204 | Fill Color 0,0,0,0 | StrokeLineJoin Round')
 if pathTarget~=points[#points] then local x,y=xy(points[#points]);image('BoxPathTarget','PathTarget',x,y);pathTarget=points[#points] end
 bang('!ShowMeter','BoxPath');bang('!UpdateMeter','BoxPath');if not deferRedraw then bang('!Redraw') end
 pathVisible=true;pathSignature=signature

end
local function advanceBoxPath(destination)
 if route and route.points and route.points[2]==destination then
  table.remove(route.points,1);refreshBoxPath(true)
 end
end
local turnDraft=true
local movesDraft=false
local settingsMeters={'SettingsShade','SettingsPanel','SettingsTitle','SettingsCheck','SettingsLabel','SettingsOK','SettingsCancel','SettingsTurn','SettingsRoute','SettingsGoals','SettingsClearSolved','SettingsTile','SettingsAnimation','SettingsHelp','SettingsAbout','SettingsBody','SettingsBack'}
local confirmMeters={'ConfirmShade','ConfirmPanel','ConfirmTitle','ConfirmText','ConfirmWarning','ConfirmOK','ConfirmCancel'}
confirmKeys=function()
 local active=confirmPending and focused
 for _,m in ipairs({'KeyConfirmEnter','KeyConfirmEscape'}) do bang('!CommandMeasure',m,active and 'Start' or 'Stop') end
end
local modalSizes={SettingsTitle={FontSize=15},SettingsCheck={W=24,H=24,FontSize=12},SettingsLabel={FontSize=12},SettingsOK={W=82,H=26,FontSize=11},SettingsCancel={W=82,H=26,FontSize=11},SettingsTurn={W=260,H=28,FontSize=11},SettingsRoute={W=260,H=28,FontSize=11},SettingsGoals={W=260,H=28,FontSize=11},SettingsClearSolved={W=260,H=26,FontSize=11},SettingsTile={W=260,H=24,FontSize=11},SettingsAnimation={W=260,H=24,FontSize=11},SettingsHelp={W=260,H=24,FontSize=11},SettingsAbout={W=260,H=24,FontSize=11},SettingsBack={W=260,H=24,FontSize=11},SettingsBody={W=552,H=210,FontSize=12},ConfirmTitle={FontSize=15},ConfirmText={W=320,H=24,FontSize=12},ConfirmWarning={W=320,H=24,FontSize=11},ConfirmOK={W=82,H=26,FontSize=11},ConfirmCancel={W=82,H=26,FontSize=11}}
function fit.modalSize(m,px) for k,v in pairs(modalSizes[m] or {}) do opt(m,k,math.max(1,(px or fit.px)(v))) end end
layoutSettings=function()
 Tooltip(nil,'Hide');hideOutcome()
 local w,h=skinWidth(),fit.height()
 local scale=math.min(fit.chrome,h/304)
 local function px(n) return math.floor(n*scale+.5) end
 local x,y=math.floor((w-px(600))/2),math.max(0,math.floor((h-px(300))/2))
 for _,m in ipairs(settingsMeters) do hideMeter(m) end
 strip('SettingsShade',0,0,w,h)
 opt('SettingsPanel','X',x);opt('SettingsPanel','Y',y);opt('SettingsPanel','Shape',string.format('Rectangle 0,0,%d,%d,%d | Fill Color 245,237,188,255 | Stroke Color 105,80,55,255 | StrokeWidth 2',px(600),px(300),px(12)))
 local function display(m,xx,yy,text)
  fit.modalSize(m,px);opt(m,'X',x+px(xx));opt(m,'Y',y+px(yy));if text then opt(m,'Text',text) end
  bang('!ShowMeter',m);bang('!UpdateMeter',m)
 end
 for _,m in ipairs({'SettingsShade','SettingsPanel'}) do bang('!ShowMeter',m);bang('!UpdateMeter',m) end
 display('SettingsTitle',300,8,ui.page=='help' and 'How to play' or ui.page=='about' and 'About RainSoko' or 'Settings')
 if ui.page~='settings' then
  local body=ui.page=='help' and table.concat({'Move every wooden box onto a green goal.','Click the skin to enable the arrow keys. Click an empty floor tile to walk there.','Click a box to select it; click a reachable destination to push it automatically.','Click the selected box again to deselect it. Undo / Redo cover whole automatic routes.','Ctrl+Z: Undo | Ctrl+Y: Redo | Ctrl+S: Save | Ctrl+O: Open level set','Choose opens level previews; use the filter to find solved or unsolved levels.'},'\n') or table.concat({'RainSoko '..(SKIN:GetVariable('RainSokoVersion') or '1.4.5'),'Level design: David W. Skinner — Sasquatch I–XI (550 levels)','Original author: sasquatch@bentonrea.com','Redistribution permitted unchanged with author attribution. See CREDITS.txt.','Thanks to JSMorley (Animate and ToolTip), brianferguson (HotKey), and the Rainmeter community.','Community release.'},'\n')
  display('SettingsBody',24,44,body);display('SettingsBack',300,278,'Back');bang('!Redraw');return
 end
 display('SettingsCheck',36,54,settingsDraft and 'X' or ' ');display('SettingsLabel',54,43)
 local left={{'SettingsTile','Tile size: '..ui.tile..' px'..(tile~=fit.preferred and (' / actual: '..tile..' px') or ' (click)')},{'SettingsAnimation','Animation: '..(ui.animation and 'On' or 'Off')},{'SettingsTurn','Turn animation: '..(turnDraft and 'On' or 'Off')},{'SettingsRoute',movesDraft and 'Box routing: Fewest player moves' or 'Box routing: Fewest pushes'},{'SettingsGoals','Highlight reachable goals: '..(ui.goals and 'On' or 'Off')},{'SettingsClearSolved','Clear solved history ('..solved.count()..' / '..#levels..')'},{'SettingsHelp','How to play'},{'SettingsAbout','About RainSoko'}}
 for i,v in ipairs(left) do
  local column=math.floor((i-1)/4);local row=(i-1)%4
  display(v[1],150+column*300,82+row*36,v[2])
 end
 display('SettingsOK',110,278);display('SettingsCancel',210,278)
 bang('!Redraw')
end
local function closeConfirm(redraw)
 Tooltip(nil,'Hide')
 confirmPending=false;confirmClickGuard=clock()+150
 confirmAction=nil
 confirmPayload=nil
 confirmMessage=nil
 confirmKeys()
 for _,m in ipairs(confirmMeters) do hideMeter(m) end
 layoutFooter();if redraw~=false then bang('!Redraw') end
end
layoutConfirm=function()
 local w,h=skinWidth(),fit.height()
 local x,y=math.floor((w-fit.px(360))/2),math.floor((h-fit.px(150))/2)
 strip('ConfirmShade',0,0,w,h)
 opt('ConfirmPanel','X',x);opt('ConfirmPanel','Y',y);opt('ConfirmPanel','Shape',string.format('Rectangle 0,0,%d,%d,%d | Fill Color 245,237,188,255 | Stroke Color 105,80,55,255 | StrokeWidth 2',fit.px(360),fit.px(150),fit.px(12)))
 opt('ConfirmTitle','X',x+fit.px(180));opt('ConfirmTitle','Y',y+fit.px(14))
 opt('ConfirmText','X',x+fit.px(180));opt('ConfirmText','Y',y+fit.px(56));opt('ConfirmText','Text',confirmMessage or 'Proceed?')
 local warning=confirmAction=='clear_solved' and 'Only this level set will be affected.' or (a.moves>0 and a.outcome~='Won' and 'All your progress will be lost.' or '')
 opt('ConfirmWarning','X',x+fit.px(180));opt('ConfirmWarning','Y',y+fit.px(80));opt('ConfirmWarning','Text',warning)
 opt('ConfirmOK','X',x+fit.px(132));opt('ConfirmOK','Y',y+fit.px(121))
 opt('ConfirmCancel','X',x+fit.px(228));opt('ConfirmCancel','Y',y+fit.px(121))
 for _,m in ipairs(confirmMeters) do fit.modalSize(m);bang('!ShowMeter',m);bang('!UpdateMeter',m) end
 bang('!Redraw')
end
local function openConfirm(message,action,payload)
 if confirmPending or settingsPending or anim or route or pose=='up' or pose=='down' then return false end
 Tooltip(nil,'Hide');hideOutcome()
 confirmPending=true;confirmMessage=message;confirmAction=action;confirmPayload=payload
 route=nil;refreshBoxPath();queued=nil;held={}
 idlePending=false;idleArmed=false;timer('MeasureIdleTimer','Stop 1')
 if pauseSettings then pauseSettings() end
 confirmKeys();layoutConfirm()
 return true
end
function ConfirmYes()
 if not confirmPending then return end
 local action,payload=confirmAction,confirmPayload
 closeConfirm(false)
 if action=='clear_solved' then
  if solved.clear() then showNotice('Solved level history cleared') else showNotice('Could not clear solved level history') end
 elseif action=='default_levels' then
  loadDefaultLevels()
 elseif action=='choose_level' and payload and payload.index then
  if payload.collection==levels and payload.from==idx then start(payload.index);autosave() end
 elseif action=='import_levels' and payload and payload.valid then
  local source=saveCollection(payload.valid,payload.filename)
  if not source then if resumeSettings then resumeSettings() end;importStatus('Could not save the level collection');return end
  replaceLevels(source,payload.valid,payload.filename);autosave()
 end
 if resumeSettings then resumeSettings() end
 bang('!Redraw')
end
function ConfirmNo()
 if not confirmPending then return end
 closeConfirm(false)
 if resumeSettings then resumeSettings() end
 importStatus(boardStatus())
 bang('!Redraw')
end
function Tooltip(name,command)
 if fit.tip and (command=='Show' or not name or fit.tip==name) then
  bang('!CommandMeasure',fit.tip,'Hide');fit.tip=nil
 end
 if command=='Show' and not settingsPending and not confirmPending and not importPending and not pickerRequest then
  fit.tip=name;bang('!CommandMeasure',name,'Show')
 end
end
function OpenSettings()
 if not ready or settingsPending or confirmPending or importPending or pickerRequest then return end
 -- Finish an active animation before opening, without interrupting its timer.
 if anim or pose=='up' or pose=='down' or route then return end
 settingsPending=true;ui.page="settings";ui.tile=fit.preferred;ui.animation=cfg("Animation",1)==1;settingsDraft=showBoxPath;turnDraft=cfg('TurnAnimation',1)==1;movesDraft=cfg('BoxRouteFewestMoves',0)==1;ui.goals=cfg('ShowReachableGoals',0)==1;held={};queued=nil
 idlePending=false;idleArmed=false;timer('MeasureIdleTimer','Stop 1')
 if pauseSettings then pauseSettings() end
 layoutSettings()
end
function CycleTileSize()
 if not settingsPending or ui.page~='settings' then return end
 local choices={32,40,48,56,64};local i=0;for j,v in ipairs(choices) do if v==ui.tile then i=j end end
 ui.tile=choices[i%#choices+1];layoutSettings()
end
function ToggleAnimation() if settingsPending then ui.animation=not ui.animation;layoutSettings() end end
function SettingsPage(page) if settingsPending and (page=='settings' or page=='help' or page=='about') then ui.page=page;layoutSettings() end end
function ToggleSettings()
 if not settingsPending or confirmPending then return end
 settingsDraft=not settingsDraft;layoutSettings()
end
function ToggleTurn() if settingsPending then turnDraft=not turnDraft;layoutSettings() end end
function ToggleRoutePreference()
 if settingsPending then movesDraft=not movesDraft;layoutSettings() end
end
function ToggleReachableGoals()
 if settingsPending then ui.goals=not ui.goals;layoutSettings() end
end
function CloseSettings(commit)
 if not settingsPending then return end
 if commit then
  showBoxPath=settingsDraft
  local goals=ui.goals and "1" or "0"
  bang("!SetVariable","ShowReachableGoals",goals);bang("!WriteKeyValue","Variables","ShowReachableGoals",goals)
  local routePreference=movesDraft and "1" or "0"
  bang("!SetVariable","BoxRouteFewestMoves",routePreference);bang("!WriteKeyValue","Variables","BoxRouteFewestMoves",routePreference)
  bang("!SetVariable","TileSize",tostring(ui.tile));bang("!WriteKeyValue","Variables","TileSize",tostring(ui.tile))
  local av=ui.animation and "1" or "0";bang("!SetVariable","Animation",av);bang("!WriteKeyValue","Variables","Animation",av)
  local turn=turnDraft and "1" or "0";bang("!SetVariable","TurnAnimation",turn);bang("!WriteKeyValue","Variables","TurnAnimation",turn)
  local result=showBoxPath and '1' or '0'
  bang('!SetVariable','ShowBoxPath',result)
  bang('!WriteKeyValue','Variables','ShowBoxPath',result)
 end
 settingsPending=false;settingsDraft=nil;layoutFooter()
 for _,m in ipairs(settingsMeters) do hideMeter(m) end
 if commit and ui.tile~=fit.preferred then resizeBoard(ui.tile) end
 updateGoalHighlights();refreshBoxPath();if resumeSettings then resumeSettings() end;bang('!Redraw')
end
function ClearSolvedHistory()
 if not settingsPending then return end
 CloseSettings(false)
 openConfirm('Clear solved level history?', 'clear_solved')
end
local function clearSelection(deferRedraw)
 local previous=selectedBox;selectedBox=nil;selectionExpires=nil;fit.goalSelectionActive=false
 local changed=updateGoalHighlights()
 if previous and a.b[previous] then
  local x,y=xy(previous);boardImage('Object'..previous,boxImage(previous),x,y);changed=true
 end
 if changed and not deferRedraw then bang('!Redraw') end
end
local function stopClip()
 if not activeClip then return end
 hideMeter('Worker'..activeClip)
 timer('Animate'..activeClip, 'End')
 activeClip=nil
end

local function positionMeter(m,x,y,pushing)
 -- Push assets include a quarter-tile of bleed on each side.
 local margin=pushing and math.floor(tile/4+0.5) or 0
 local xx,yy,w=math.floor(x+0.5)-margin,math.floor(y+0.5)-margin,tile+2*margin
 local c=positionCache[m] or {};positionCache[m]=c
 if c.x~=xx then opt(m,'X',xx);c.x=xx end
 if c.y~=yy then opt(m,'Y',yy);c.y=yy end
 if c.w~=w then opt(m,'W',w);opt(m,'H',w);c.w=w end
end

local function player(stance,k,to,f)

 local x,y=xy(k or a.pos)
 if to then local xx,yy=xy(to);x=x+(xx-x)*f;y=y+(yy-y)*f end
 local m='MovingPlayer'
 if activeClip then
  if not to then hideMeter(m) end
  local layer='Worker'..activeClip
  positionMeter(layer,x,y,stance=='Push');bang('!UpdateMeter',layer)
 else
  positionMeter(m,x,y,stance=='Push')
  if not to then
   opt(m,'ImageName',root..'Graphics\\Worker\\'..a.dir..stance..'.png');bang('!ShowMeter',m)
  end
  bang('!UpdateMeter',m)
 end

end

local function play(action,ms,stance,k,to,f,deferDraw)
 local clip=a.dir..action
 if activeClip==clip and (action=='Walk' or action=='Push') then
  player(stance,k,to,f);return
 end

 stopClip()
 local measure=cfg('UseAnimate',1)==1 and SKIN:GetMeasure('Animate'..clip)
 -- Before Start, Animate 2.2 reports zero until all frames are ready.
 -- Skip this entire playback if extraction is still running.
 if measure and (tonumber(measure:GetValue()) or 0)>0 then
  activeClip=clip
  local m='Worker'..clip
  local x,y=xy(k or a.pos)
  if to then local xx,yy=xy(to);x=x+(xx-x)*f;y=y+(yy-y)*f end
  positionMeter(m,x,y,stance=='Push')
  opt('Animate'..clip,'Speed',math.max(10,math.floor(ms/4+0.5)))
  timer('Animate'..clip,'Start')
  bang('!ShowMeter',m)
 end
 if to then
  if activeClip then hideMeter('MovingPlayer') else opt('MovingPlayer','ImageName',root..'Graphics\\Worker\\'..a.dir..stance..'.png');bang('!ShowMeter','MovingPlayer') end
 end
 player(stance,k,to,f);if not deferDraw then bang('!Redraw') end

end

-- Generated turning frames are static PNGs, driven by the existing movement timer.
local turnDirections={Up=0,Right=1,Down=2,Left=3}
local function turnPlan(from,to,push,duration)
 if cfg('TurnAnimation',1)==0 or not turnDirections[from] or not turnDirections[to] or from==to then return nil end
 local delta=(turnDirections[to]-turnDirections[from])%4
 local count=delta==2 and 5 or 3
 local ms=math.max(40,math.min(1000,cfg(delta==2 and 'TurnDuration180' or 'TurnDuration90',delta==2 and 200 or 120)))
 if push then ms=math.max(40,math.floor(ms*math.max(0.5,math.min(1,cfg('PushTurnScale',0.75)))+0.5)) end
 return {from=from,to=to,count=count,ms=ms,push=push,base=duration}
end
local function turnPlayer(z,elapsed,pos)
 local t=z.turn;local k=math.min(t.count,math.floor(math.max(0,elapsed)/t.ms*(t.count+1)))
 local x,y=xy(z.old);local xx,yy=xy(z.new);positionMeter('MovingPlayer',x+(xx-x)*pos,y+(yy-y)*pos,false)
 if t.frame~=k then

  local name=k==0 and (t.from..'Stand.png') or ('Turns\\'..t.from..t.to..k..'.png')
  opt('MovingPlayer','ImageName',root..'Graphics\\Worker\\'..name);t.frame=k;bang('!ShowMeter','MovingPlayer')
 end
 bang('!UpdateMeter','MovingPlayer')
end
local function resting()
 stopClip();player('Stand');bang('!Redraw')
end

local function stopTap()
 tapArmed=false;tapPending=nil;tapToken=nil
 timer('MeasureTapTimer','Stop 1')
end

local function armIdle()
 if not ready then return end
 idleArmed=false;timer('MeasureIdleTimer','Stop 1');idlePending=cfg('ThinkPose',1)==1 and not a.outcome;defer()
end
local function reset()
 notice,noticeUntil=nil,nil
 continuousTimer=nil;continuousToken=nil;continuousTicks=0;positionCache={}

 outcomeUntil=nil;hideOutcome()
 route,selectedBox=nil,nil;selectionExpires=nil;fit.goalSelectionActive=false;fit.goalHighlights={};refreshBoxPath()
 timer('MeasureMovementTimer','Stop 1');timer('MeasureMovementTimerB','Stop 1');timer('MeasurePoseTimer','Stop 1');timer('MeasureIdleTimer','Stop 1');stopTap();stopClip();motionToken=nil;poseToken=nil;anim=nil;pose=nil;queued=nil;held={};idleArmed=false;idlePending=false;defer();hideMeter('MovingBox')
end
function fit.position()
 local ar=fit.area;if not ar then return end
 local x=tonumber(SKIN:GetVariable('CURRENTCONFIGX')) or ar[1]
 local y=tonumber(SKIN:GetVariable('CURRENTCONFIGY')) or ar[2]
 local nx=math.max(ar[1],math.min(x,ar[1]+ar[3]-skinWidth()))
 local ny=math.max(ar[2],math.min(y,ar[2]+ar[4]-fit.height()))
 if nx~=x or ny~=y then bang('!Move',tostring(nx),tostring(ny)) end
end
function fit.monitor()
 local x=tonumber(SKIN:GetVariable('CURRENTCONFIGX')) or 0
 local y=tonumber(SKIN:GetVariable('CURRENTCONFIGY')) or 0
 local w=tonumber(SKIN:GetVariable('CURRENTCONFIGWIDTH')) or 1
 local h=tonumber(SKIN:GetVariable('CURRENTCONFIGHEIGHT')) or 1
 return workArea(x,y,w,h)
end
function fit.apply(area)
 local total=boxCounts()
 local _,digits=formatCounter(total):gsub('[^\128-\191]','')
 fit.boxDigits=digits
 fit.area=area or fit.monitor()
 local aw,ah=fit.area[3],fit.area[4]
 fit.chrome=math.min(1,aw/604,ah/324)
 frame=math.max(1,fit.px(8));logoGap=fit.px(30);logoTop=frame+logoGap;headerInset=fit.px(10);headerSpacing=fit.px(20)
 fit.scale=math.min(fit.chrome,math.max(.001,(aw-2*frame-2*headerInset-headerSpacing-1)/(wordmarkWidth+buttonSpan)))
 logoHeight=math.max(1,math.floor(headerHeight*fit.scale+.5));logoWidth=math.max(1,math.floor(wordmarkWidth*fit.scale+.5))
 for n=fit.preferred,1,-1 do
  tile=n;local b=fit.badgeTile(n);badgeWidth=math.floor(b*1.85+.5);badgeHeight=math.floor(b*1.4+.5);badgeInset=math.floor(b/2+.5);badgeGap=math.floor(b/6+.5)
  logoLayout()
  if skinWidth()<=aw and fit.height()<=ah then break end
 end
 if skinWidth()>aw or fit.height()>ah then bang("!Log","[RainSoko] Work area too small for this level even at 1 px per tile", "Warning") end
end
resizeBoard=function(size,area)
 local oldSelection,expiry,oldOutcome=selectedBox,selectionExpires,outcomeUntil
 local active=fit.goalSelectionActive
 reset();fit.preferred=size;fit.apply(area)
 selectedBox,selectionExpires,outcomeUntil=oldSelection,expiry,oldOutcome
 fit.goalSelectionActive=active;updateGoalHighlights()
 render();resting();refreshBoxPath();armIdle();fit.position()
end
start=function(i)
 local b=G.start(levels[i])
 assert(b.w*b.h<=capacity,'Level exceeds 2048 cells')
 reset();a=b;idx=i;fit.apply()
 render();resting();armIdle();fit.position()
end
function Initialize()
 root=SKIN:GetVariable('@')
 G=dofile(root..'Scripts\\Game.lua')
 solved.module=dofile(root..'Scripts\\SolvedLevels.lua');solved.file=root..'Savegames\\SolvedLevels.txt';solved.db=solved.module.load(solved.file)
 showBoxPath=cfg('ShowBoxPath',0)==1
 tile=math.max(32,math.min(256,math.floor(tonumber(SKIN:GetVariable('TileSize')) or 48)));fit.preferred=tile
 badgeWidth=math.floor(tile*1.85+0.5)
 badgeHeight=math.floor(tile*1.4+0.5)
 badgeInset=math.floor(tile/2+0.5)
 badgeGap=math.floor(tile/6+0.5)
 boardTop=math.max(78,12+badgeHeight+6)
 capacity=2048
 path=root..'Levels\\'..(SKIN:GetVariable('LevelFile') or defaultLevelFile)
 local ok,loaded,filename=pcall(G.load,path);local checked=ok and validLevels(loaded) or {};loaded=ok and #checked==#loaded and checked or {}
 if #loaded==0 then
  bang('!Log','[RainSoko] Invalid or missing configured level set; using bundled default','Warning')
  path=root..'Levels\\'..defaultLevelFile;ok,loaded,filename=pcall(G.load,path);checked=ok and validLevels(loaded) or {};loaded=ok and #checked==#loaded and checked or {}
 end
 if #loaded==0 then bang('!Log','[RainSoko] Default level set missing or invalid; reinstall the original level files','Error');bang('!DeactivateConfig');return end
 levels=loaded;fit.collectionName=filename;solved.bind()
 start(1)
 if SKIN:GetVariable('ResumeGame')=='1' then Load(true) end
end
local function nextInput(allowHeld,deferRedraw)
 if queued then return queued end
 if route then
  local direction=route.steps[route.index]
  if direction then
   route.index=route.index+1
   return {direction=direction,automatic=true}
  end
  if route.target then clearSelection(deferRedraw) end
  route=nil;refreshBoxPath(deferRedraw)
 end
 local direction=allowHeld and held[#held]
 if direction then return {direction=direction,keyboard=true} end
end
function Update()
 if not ready then return 0 end
 if not anim and not route and pose~="up" and pose~="down" and not settingsPending and not confirmPending and not pickerRequest and not importPending and clock()-fit.lastCheck>=1000 then
  fit.lastCheck=clock();local ar=fit.monitor();local old=fit.area
  local x,y=SKIN:GetVariable("CURRENTCONFIGX"),SKIN:GetVariable("CURRENTCONFIGY")
  if x==fit.lastX and y==fit.lastY then
   if not old or ar[3]~=old[3] or ar[4]~=old[4] then resizeBoard(fit.preferred,ar) else fit.area=ar;fit.position() end
  end;fit.lastX,fit.lastY=x,y
 end
 if selectionExpires and clock()>=selectionExpires then clearSelection() end
 if settingsPending or confirmPending then return 0 end
 refreshBoxPath()
 if fit.outcomeTimer and outcomeIcon and not outcomeClip and SKIN:GetVariable('UseAnimate')~='0' then showOutcomeIcon(a.outcome) end
 if noticeUntil and os.time()>=noticeUntil then
  notice=nil;noticeUntil=nil;updateFooter();bang('!Redraw')
 end
 if pickerRequest and pickerRequest.deadline and os.time()>pickerRequest.deadline then
  PickerClosed(pickerRequest.token);bang('!DeactivateConfig',SKIN:GetVariable('CURRENTCONFIG')..'\\LevelSelection');showNotice('Could not open level selection')
 end
 if confirmPending or pickerRequest or importPending then return 0 end
 if footerDirty and not anim then footerDirty=false;layoutFooter();bang('!Redraw') end
 if cooldown>0 then cooldown=cooldown-1;return 0 end
 if anim or pose=='up' or pose=='down' then return 0 end
 local q=nextInput(false)
 if q then move(q.direction,q.keyboard,nil,q.automatic)
 elseif pose=='think' and tapPending then
  armTap(tapPending)
 elseif idlePending and not pose then idlePending=false;idleArmed=true;timer('MeasureIdleTimer','Execute 1') end
 return 0
end
local function openSave(fileName)
 return io.open(fileName,'rb') or io.open(fileName..'.bak','rb')
end
local function writeSave(fileName)
 local temporary,backup=fileName..'.tmp',fileName..'.bak'
 local file=io.open(temporary,'wb')
 if not file then return false end
 local record={path,tostring(idx)}
 for _,h in ipairs(a.history) do
  local d=h.d
  local direction=d==-a.w and 'Up' or d==a.w and 'Down' or d==-1 and 'Left' or 'Right'
  record[#record+1]=h.undoStart and (direction..'|'..h.undoStart) or direction
 end
 local written=file:write(table.concat(record,'\n')..'\n')
 local closed=file:close()
 if not written or not closed then os.remove(temporary);return false end
 local previous=io.open(fileName,'rb')
 if previous then
  previous:close()
  os.remove(backup)
  if not os.rename(fileName,backup) then os.remove(temporary);return false end
 end
 if not os.rename(temporary,fileName) then
  if previous then os.rename(backup,fileName) end
  os.remove(temporary)
  return false
 end
 os.remove(backup)
 return true
end
autosave=function()
 if SKIN:GetVariable('AutoSave')=='1' then
  local ok=writeSave(root..'Savegames\\CurrentGame.txt')
  if not ok and not fit.saveWarning then bang('!Log','[RainSoko] Autosave failed; check write access to Savegames','Warning') end
  fit.saveWarning=not ok
 end
end
local function progress()
 return ' (Moves: '..formatCounter(a.moves)..', Pushes: '..formatCounter(a.pushes)..')'
end
function Save()
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 if writeSave(root..'Savegames\\ManualGame.txt') then
  showNotice('Saved level '..formatCounter(idx)..progress())
 else
  showNotice('Could not save the game')
 end
end
function Load(automatic)
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 local dir=root..'Savegames\\'
 local file=not automatic and openSave(dir..'ManualGame.txt')
 local manual=file~=false and file~=nil
 if not file then file=openSave(dir..'CurrentGame.txt') end
 local function notice(message) if not automatic then showNotice(message) end end
 if not file then notice('No saved game found');return end
 local source=(file:read('*l') or ''):gsub('\r$','')
 local savedIndex=tonumber(file:read('*l'))
 local history={}
 for direction in file:lines() do history[#history+1]=direction:gsub('\r$','') end
 file:close()
 local fileName=source:match('[^\\/]+$')
 local ok,loaded,filename=pcall(G.load,source)
 if not ok and fileName and (fileName==defaultLevelFile or fileName:match("^DavidWSkinner Sasquatch [IVX]+%.[%a]+$")) then
  source=root..'Levels\\'..fileName
  ok,loaded,filename=pcall(G.load,source)
 elseif not ok and fileName and fileName:match('^ImportedLevels%-%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d%-%d+%.txt$') then
  source=dir..fileName
  ok,loaded,filename=pcall(G.load,source)
 end
 if not ok then notice('Saved level set is unavailable');return end
 if not savedIndex or not loaded[savedIndex] then notice('Saved game is invalid');return end
 if #validLevels(loaded)~=#loaded then notice('Saved level set contains invalid levels');return end
 local valid,board=pcall(G.start,loaded[savedIndex])
 if not valid or board.w*board.h>capacity then notice('Saved game is invalid');return end
 for i,line in ipairs(history) do
  local direction,first=line:match('^(%a+)|(%d+)$')
  direction=direction or line;first=tonumber(first)
  if first and (first<1 or first>i or (first<i and (not board.history[i-1] or board.history[i-1].undoStart~=first))) then notice('Saved game is invalid');return end
  if not G.step(board,direction,true) then notice('Saved game is invalid');return end
  board.history[i].undoStart=first
 end
 reset()
 path,levels,idx,a=source,loaded,savedIndex,board;fit.collectionName=filename;solved.bind();fit.apply()
 render();resting();armIdle();fit.position()
 if not automatic then
  autosave()
  notice((manual and 'Loaded level ' or 'Loaded autosave of level ')..formatCounter(idx)..progress())
 end
end
local function token()
 timerSerial=timerSerial+1
 return timerSerial
end
local function callback(m,name,id)
 opt(m,name,'[!CommandMeasure Game "'..name..'('..id..')"]')
end
local function runTimer(m,list)
 opt(m,'ActionList1',list)
 bang('!UpdateMeasure',m)
 timer(m,'Execute 1')
end
local function startContinuous(m,id,interval,waitFirst)
 continuousTimer=m;continuousToken=id;lastMotionTimer=m;continuousTicks=0;continuousLimit=512
 callback(m,'Tick',id)
 runTimer(m,(waitFirst and ('Wait '..interval..' | ') or '')..'Repeat Tick, '..interval..', '..continuousLimit)

end
local function runMotion(m,ms,frames,id)
 callback(m,'Finish',id)
 if frames==0 then runTimer(m,'Wait '..math.floor(ms)..' | Finish');return end
 callback(m,'Tick',id)
 local list={}
 for i=1,frames do
  local dt=math.floor(i*ms/frames)-math.floor((i-1)*ms/frames)
  list[#list+1]='Wait '..dt..' | Tick'
 end
 runTimer(m,table.concat(list,' | ')..' | Wait 1 | Finish')
end
local function runPose(ms,id)
 local m='MeasurePoseTimer'
 callback(m,'PoseFinish',id)
 runTimer(m,'Wait '..math.floor(ms)..' | PoseFinish')
end
local function updateKeyboard()
 if not ready then return end
 local active=focused
 if active==keyboardActive then return end
 keyboardActive=active
 if not active then held={} end
 if not active and queued and queued.keyboard then
  queued=nil
  if not anim and not pose then armIdle() end
 end
 for _,d in ipairs({'Up','Down','Left','Right','ShortcutUndo','ShortcutRedo','ShortcutSave','ShortcutOpen'}) do
  timer('Key'..d,active and 'Start' or 'Stop')
 end
 updateFooter();bang('!Redraw')
end

function SetFocus(value)
 if not value then Tooltip(nil,'Hide') end
 focused=value==true
 updateKeyboard();confirmKeys()
end

function Ready()
 if not a then return end
 ready=true;resting();armIdle();updateKeyboard();confirmKeys()
end

local function moveImpl(d,keyboard,movementTimer,automatic)
 if a.outcome then return end
 if keyboard and not keyboardActive then return end
 if not ({Up=true,Down=true,Left=true,Right=true})[d] then return end
 if not automatic then if route and route.target then clearSelection() end;route=nil;refreshBoxPath() end
 if anim or pose=='up' or pose=='down' or cooldown>0 then queued={direction=d,keyboard=keyboard,automatic=automatic};return end
 queued=nil;idlePending=false;if idleArmed then timer('MeasureIdleTimer','Stop 1') end;idleArmed=false
 if pose then
  stopTap()
  queued={direction=d,keyboard=keyboard,automatic=automatic}
  if cfg('Animation',1)==0 then
   pose=nil;resting();defer();return
  end
  pose='up'
  local duration=math.max(40,cfg('StandUpDuration',200))
  poseToken=token()
  play('Rise',duration,'Think')
  runPose(duration,poseToken)
  return
 end

 local old=a.pos;local previousDir=a.dir;local ok=G.step(a,d);a.dir=d
 if not ok then if route and route.target then clearSelection() end;route=nil;refreshBoxPath();resting();armIdle();return end
 solved.record()
 local h=a.history[#a.history]
 if automatic and route and route.undoStart then h.undoStart=route.undoStart end
 -- Only a successful keyboard push of a different box clears the selection.
 if keyboard and not automatic and h.box and selectedBox and h.box~=selectedBox then
  clearSelection(true)
 end
 local selectedMoving=h.box and selectedBox==h.box
 if selectedMoving then
  local destination=h.box+h.d
  selectedBox=destination;selectionExpires=nil
  if fit.goalSelectionActive then fit.goalSelectionActive=false;updateGoalHighlights() end
 end
 local duration=math.max(40,h.box and cfg('PushDuration',200) or cfg('WalkDuration',160))
 local m=movementTimer or (lastMotionTimer=='MeasureMovementTimer' and 'MeasureMovementTimerB' or 'MeasureMovementTimer')
 if cfg('Animation',1)==0 then
  if selectedMoving then advanceBoxPath(h.box+h.d) end
  if route and route.target and selectedBox==route.target and route.index>#route.steps then clearSelection() end
  render();resting()
  if (#held==0 and not route) or a.outcome then
   if route and route.target then clearSelection() end;route=nil;refreshBoxPath();autosave();armIdle();return
  end
  anim={timer=m,frames=0}
  motionToken=token()
  runMotion(m,duration,0,motionToken)
  return
 end
 local interval=16
 local frames=math.max(1,math.floor(duration/interval+0.5))
 anim={old=old,new=a.pos,box=h.box,selected=selectedMoving,d=h.d,n=0,frames=frames,timer=m};if h.box then hideMeter('Object'..h.box);local x,y=xy(h.box);positionCache.MovingBox=nil;image('MovingBox',(a.goals[h.box+h.d] and 'BoxOnGoal' or 'Box')..(selectedMoving and 'Selected' or ''),x,y) end
 motionToken=continuousToken or token()
 local turning=turnPlan(previousDir,d,h.box~=nil,duration)
 if turning then
  anim.turn=turning;stopClip();anim.visualStarted=clock();turnPlayer(anim,0,0);bang('!Redraw')
  -- Walk and rotate together. For pushes, face the box before it starts moving.
  duration=h.box and (duration+turning.ms) or math.max(duration,turning.ms)
 else play(h.box and 'Push' or 'Walk',duration,h.box and 'Push' or 'Stand',old) end
 anim.duration=duration;anim.interval=interval;local inherited=math.min(carryTime,anim.turn and interval or duration/2);anim.started=(anim.visualStarted or clock())-inherited;carryTime=0;anim.smooth=cfg('SmoothMovement',1)==1
 if not continuousTimer then
  startContinuous(m,motionToken,interval,false)
 end
end
move=function(...)
 beginDraw();moveImpl(...);endDraw()
end
local function tickImpl(id)
 if not anim or id~=motionToken then return end
 local z=anim;local now=clock()
 local elapsed=math.max(0,now-z.started)
 local f=math.min(1,elapsed/z.duration);local pos=z.smooth and f or 1
 local turning=z.turn and elapsed<z.turn.ms
 local switched=false
 if z.turn and z.turn.push then pos=elapsed<z.turn.ms and 0 or math.min(1,(elapsed-z.turn.ms)/z.turn.base);if not z.smooth and elapsed>=z.turn.ms then pos=1 end end
 if z.turn and not turning and not z.turn.done then
  z.turn.done=true
  if f<1 then
   local remaining=z.duration-elapsed
   if not z.box and remaining<math.max(0,cfg('TurnClipMinRemaining',45)) then
    -- A very short tail does not justify starting and stopping an APNG.
    opt('MovingPlayer','ImageName',root..'Graphics\\Worker\\'..a.dir..'Stand.png');bang('!ShowMeter','MovingPlayer');player('Stand',z.old,z.new,pos)
   else play(z.box and 'Push' or 'Walk',z.turn.base,z.box and 'Push' or 'Stand',z.old,z.new,pos,true) end
  else player('Stand',z.new) end
  switched=true
 end
 if z.box then

  local x,y=xy(z.box);local xx,yy=xy(z.box+z.d)
  positionMeter('MovingBox',x+(xx-x)*pos,y+(yy-y)*pos,false)
  bang('!UpdateMeter','MovingBox')
 end
 if turning then turnPlayer(z,elapsed,pos) elseif not switched then player(z.box and 'Push' or 'Stand',z.old,z.new,pos) end
 if f>=1 then

  carryTime=math.min(z.duration/2,math.max(0,now-z.started-z.duration))
  Finish(id)
 else
  bang('!Redraw')
 end
end
function Tick(id)
 if not anim or id~=motionToken then return end
 if continuousTimer then continuousTicks=continuousTicks+1 end
 beginDraw();tickImpl(id);endDraw()
 -- Switch to the other timer only if this continuous sequence is still active.
 if anim and continuousTimer and continuousToken==id and continuousTicks>=continuousLimit then
  local old=continuousTimer;local nextTimer=old=='MeasureMovementTimer' and 'MeasureMovementTimerB' or 'MeasureMovementTimer'
  timer(old,'Stop 1');motionToken=token();anim.timer=nextTimer
  startContinuous(nextTimer,motionToken,anim.interval,true)
 end
end
function Finish(id)
 if not anim or id~=motionToken then return end
 local z=anim;anim=nil;motionToken=nil;hideMeter('MovingBox')
 if z.box and z.selected then advanceBoxPath(z.box+z.d) end
 if route and route.target and selectedBox==route.target and route.index>#route.steps then clearSelection(true) end
 if z.box then
  local moved=z.box+z.d
  for k in pairs(a.b) do
   if k==moved or (a.outcome=='Stuck' and (k==a.deadlockBox or a.frozen[k])) then
    local x,y=xy(k)
    boardImage('Object'..k,boxImage(k),x,y)
   end
  end
 end
 displayCounter('MoveCount',a.moves);displayCounter('PushCount',a.pushes)
 if z.box then local _,progress=boxCounts();displayCounter('BoxesOnGoalsCount',progress,boxBadgeFont()) end
 autosave()

 local nextMove=not a.outcome and nextInput(true,true)
 if nextMove and not a.outcome then
  -- The finishing ActionList can still be active. Start the next step on
  -- the other timer and leave a matching Animate clip playing.
  local nextTimer=continuousTimer or (z.timer=='MeasureMovementTimer' and 'MeasureMovementTimerB' or 'MeasureMovementTimer')
  move(nextMove.direction,nextMove.keyboard,nextTimer,nextMove.automatic)
  if anim then bang('!Redraw') else carryTime=0 end
  if not anim and continuousTimer then timer(continuousTimer,'Stop 1');continuousTimer=nil;continuousToken=nil;updateFooter();bang('!Redraw') end
 else
  carryTime=0
  if continuousTimer then timer(continuousTimer,'Stop 1');continuousTimer=nil;continuousToken=nil end
  queued=nil;if route and route.target then clearSelection(true) end;route=nil;refreshBoxPath(true);updateFooter();resting();armIdle()
 end
end
function StartThinking()
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 if not idleArmed then return end
 idleArmed=false
 if anim or pose or queued or route or a.outcome then return end
 if cfg('Animation',1)==0 then
  pose='think';player('Think');bang('!Redraw');return
 end
 pose='down'
 local duration=math.max(40,cfg('SitDownDuration',600))
 poseToken=token()
 play('Sit',duration,'Stand')
 runPose(duration,poseToken)
end

function PoseFinish(id)
 if not poseToken or id~=poseToken then return end
 poseToken=nil
 if pose=='down' then
  pose='think';stopClip();player('Think');bang('!Redraw')
  if not queued then armTap(0) end
  defer()
 elseif pose=='up' then
  pose=nil;resting();defer();if not queued then armIdle() end
 end
end

armTap=function(elapsed)
 tapPending=nil
 if cfg('FootTap',1)~=1 or cfg('Animation',1)==0 then return end
 local interval=math.max(0,math.floor(cfg('FootTapInterval',2500)))
 local duration=math.max(40,math.floor(cfg('FootTapDuration',400)))
 local wait=math.max(1,interval-elapsed)
 tapToken=token()
 callback('MeasureTapTimer','Tap',tapToken)
 callback('MeasureTapTimer','TapFinish',tapToken)
 tapArmed=true
 runTimer('MeasureTapTimer','Wait '..wait..' | Tap | Wait '..duration..' | TapFinish')
end

function Tap(id)
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 if not tapArmed or id~=tapToken or pose~='think' or queued or route then return end
 play('Tap',math.max(40,cfg('FootTapDuration',400)),'Think')
end

function TapFinish(id)
 if not tapArmed or id~=tapToken or pose~='think' then return end
 tapArmed=false;tapToken=nil;stopClip();player('Think');bang('!Redraw')
 -- Reuse the same timer only after its last action exits. Account for the
 -- three 50-ms Lua updates used to defer the next Execute1.
 tapPending=math.max(40,math.floor(cfg('FootTapDuration',400)))+150
 defer()
end

pauseSettings=function()
 stopTap();if pose=='think' then stopClip();player('Think') end
end
resumeSettings=function()
 if pose=='think' then stopTap();stopClip();player('Think');armTap(0) else armIdle() end
end
function Shortcut(action)
 if not focused or not keyboardActive or not ready or settingsPending or confirmPending or importPending or pickerRequest then return end
 if action=='Undo' then Undo() elseif action=='Redo' then Redo() elseif action=='Save' then Save() elseif action=='Open' then OpenLevels() end
end
function KeyDown(d)
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 if not keyboardActive then return end
 for _,key in ipairs(held) do if key==d then return end end
 held[#held+1]=d
 move(d,true)
end
function KeyUp(d)
 for i,key in ipairs(held) do
  if key==d then table.remove(held,i);break end
 end
end
function ClickBoard(x,y)
 if settingsPending or confirmPending or importPending or pickerRequest or clock()<confirmClickGuard then return end
 if not ready or type(x)~='number' or type(y)~='number' then return end
 local column,row=math.floor((x-fit.boardLeft)/tile),math.floor((y-boardTop)/tile)
 if column<0 or column>=a.w or row<0 or row>=a.h then return end
 local target=row*a.w+column+1
 if a.outcome then
  if a.c[target]~='outside' then DismissOutcome() end
  return
 end
 if anim then return end
 if a.b[target] then
  local previous=selectedBox
  selectedBox=target~=previous and target or nil
  fit.goalSelectionActive=selectedBox~=nil;updateGoalHighlights()
  selectionExpires=nil
  route=nil;refreshBoxPath();queued=nil;held={}
  if previous and a.b[previous] then local px,py=xy(previous);boardImage('Object'..previous,boxImage(previous),px,py) end
  local tx,ty=xy(target);boardImage('Object'..target,boxImage(target),tx,ty);bang('!Redraw')
  if selectedBox and not G.canReachBox(a,selectedBox) then selectionExpires=clock()+1000 end
  return
 end
 local hadSelection=selectedBox~=nil
 local steps,box=G.mouseRoute(a,target,selectedBox,cfg('BoxRouteFewestMoves',0)==1)
 if not steps or (hadSelection and #steps==0) then
  if selectedBox then clearSelection();route=nil;refreshBoxPath();showNotice('No push route to that square') end
  return
 end
 if box and a.b[box] and box~=selectedBox then
  local previous=selectedBox;selectedBox=box;selectionExpires=nil
  if previous and a.b[previous] then local px,py=xy(previous);boardImage('Object'..previous,boxImage(previous),px,py) end
  local bx,by=xy(box);boardImage('Object'..box,boxImage(box),bx,by);bang('!Redraw')
 end
 queued=nil;held={}
 route=#steps>0 and {steps=steps,index=1,target=selectedBox and target or nil,undoStart=selectedBox and (#a.history+1) or nil} or nil
 if route and route.target then
  route.points=G.boxPath(a,steps,selectedBox,target)
  if fit.goalSelectionActive then
   fit.goalSelectionActive=false
   if updateGoalHighlights() then bang('!Redraw') end
  end
 end
 refreshBoxPath()
 if hadSelection and #steps==0 then showNotice('No push route to that square') end
end
function Undo() if settingsPending or confirmPending or importPending or pickerRequest then return end; reset();G.undoAction(a);render();resting();armIdle();autosave() end
function Redo() if settingsPending or confirmPending or importPending or pickerRequest or not a.redo or #a.redo==0 then return end;reset();if G.redoAction(a)>0 then solved.record() end;render();resting();armIdle();autosave() end
function Restart() if settingsPending or confirmPending or importPending or pickerRequest then return end; start(idx);autosave() end
function Next(d)
 if settingsPending or confirmPending or importPending or pickerRequest then return end
 local target=(idx-1+d)%#levels+1
 if target==idx then return end
 if a.moves>0 and a.outcome~='Won' then
  openConfirm('Open level '..formatCounter(target)..'?', 'choose_level', {collection=levels,from=idx,index=target})
 else
  start(target);autosave()
 end
end
importStatus=function(message)
 showNotice(message)
end

validLevels=function(candidates)
 local valid={}
 for _,level in ipairs(candidates) do
  local width,players,boxes,goals=0,0,0,0
  for _,row in ipairs(level.rows) do
   width=math.max(width,#row)
   local _,p=row:gsub('[@+]','')
   local _,b=row:gsub('[$*]','')
   local _,g=row:gsub('[.*+]','')
   players=players+p;boxes=boxes+b;goals=goals+g
  end
  if players==1 and boxes>0 and goals>=boxes and width*#level.rows<=capacity
     then
   local ok,b=pcall(G.start,level)
   if ok then
    local enclosed=true
    for k,c in ipairs(b.c) do if c=='floor' and (k<=b.w or k>b.w*(b.h-1) or (k-1)%b.w==0 or k%b.w==0) then enclosed=false;break end end
    if enclosed then valid[#valid+1]=level end
   end
  end
 end
 return valid
end

replaceLevels=function(source,valid,filename)
 path=source;levels=valid;fit.collectionName=filename;solved.bind();start(1)
end

loadDefaultLevels=function()
 local source=root..'Levels\\'..defaultLevelFile
 local ok,loaded=pcall(G.load,source);local checked=ok and validLevels(loaded) or {};loaded=ok and #checked==#loaded and checked or {}
 if #loaded==0 then importStatus('Could not open the default level set');return end
 replaceLevels(source,loaded)
 autosave()
 showNotice('Default level set loaded ('..#loaded..' levels)')
end

local function previewRows(board)
 local inside=interiorCells(board)
 local rows={}
 for y=0,board.h-1 do
  local cells={}
  for x=0,board.w-1 do
   local k=y*board.w+x+1
   local c=board.c[k]
   local icon=' '
   if c=='wall' then
    if inside[k] then
     icon='#'
    else
     local mask=outerWallMask(board.w,k,x,inside)
     if mask>0 then icon=string.char(64+mask) end
    end
   elseif c=='floor' then
    if k==board.pos then icon=board.goals[k] and '@' or 'p'
    elseif board.b[k] then icon=board.goals[k] and '*' or '$'
    else icon=board.goals[k] and 'g' or '.' end
   end
   cells[#cells+1]=icon
  end
  rows[#rows+1]=table.concat(cells)
 end
 return table.concat(rows,'\n')
end

local function pickerConfig()
 return SKIN:GetVariable('CURRENTCONFIG')..'\\LevelSelection'
end
workArea=function(x,y,w,h)
 local best,score
 for i=0,32 do
  local suffix=i==0 and '' or '@'..i
  local ax=tonumber(SKIN:GetVariable('WORKAREAX'..suffix))
  local ay=tonumber(SKIN:GetVariable('WORKAREAY'..suffix))
  local aw=tonumber(SKIN:GetVariable('WORKAREAWIDTH'..suffix))
  local ah=tonumber(SKIN:GetVariable('WORKAREAHEIGHT'..suffix))
  if ax and ay and aw and ah and aw>0 and ah>0 then
   local n=math.max(0,math.min(x+w,ax+aw)-math.max(x,ax))*math.max(0,math.min(y+h,ay+ah)-math.max(y,ay))
   local cx,cy=x+w/2,y+h/2
   local dx=math.max(ax-cx,0,cx-ax-aw);local dy=math.max(ay-cy,0,cy-ay-ah)
   local rank=n>0 and n or -(dx*dx+dy*dy)
   if not score or rank>score then best={ax,ay,aw,ah};score=rank end
  end
 end
 return best or {0,0,1920,1080}
end
function solved.manifest()
 local ids={};for i=1,#levels do if solved.ids[i] then ids[#ids+1]=i end end
 return 'Solved '..(SKIN:GetVariable('OpenFirstUnsolvedLevelPage')=='0' and '0' or '1')..' '..table.concat(ids,',')
end
function OpenLevelPicker()
 Tooltip(nil,'Hide')
 if settingsPending or confirmPending or not ready or importPending or pickerRequest or anim or route or pose=='up' or pose=='down' then return end
 local available,rows={},{}
 for i,level in ipairs(levels) do
  local ok,board=pcall(G.start,level)
  if ok and board.w*board.h<=capacity then available[i]=true;rows[#rows+1]=tostring(i)..'\n'..previewRows(board)..'\n' end
 end
 if not next(available) then importStatus('No level previews available');return end
 pickerSerial=pickerSerial+1
 local token=os.time()..'-'..pickerSerial
 local x=tonumber(SKIN:GetVariable('CURRENTCONFIGX')) or 0
 local y=tonumber(SKIN:GetVariable('CURRENTCONFIGY')) or 0
 local w,h=skinWidth(),fit.height()
 local area=workArea(x,y,w,h)
 local filename=root..'Savegames\\LevelSelection.txt'
 local f=io.open(filename,'wb');if not f then importStatus('Could not prepare level selection');return end
 local ok=f:write(table.concat({token,SKIN:GetVariable('CURRENTCONFIG'),tostring(idx),table.concat({x,y,w,h,area[1],area[2],area[3],area[4]},' '),solved.manifest(),table.concat(rows,'\n')},'\n'));local closed=f:close()
 if not ok or not closed then importStatus('Could not prepare level selection');return end
 pickerRequest={token=token,collection=levels,from=idx,available=available,deadline=os.time()+10}
 held={};queued=nil;idleArmed=false;idlePending=false;timer('MeasureIdleTimer','Stop 1');if pauseSettings then pauseSettings() end
 bang('!ActivateConfig',pickerConfig(),'LevelSelection.ini')
end
function PickerReady(token)
 if pickerRequest and pickerRequest.token==token then pickerRequest.deadline=nil end
end
function PickerSelect(token,target)
 local request=pickerRequest
 if not request or token~=request.token or not request.available[target] then return end
 pickerRequest=nil
 os.remove(root..'Savegames\\LevelSelection.txt')
 bang('!DeactivateConfig',pickerConfig())
 if request.collection==levels and request.from==idx then
  if openConfirm('Open level '..formatCounter(target)..'?', 'choose_level', {collection=request.collection,from=request.from,index=target}) then return end
 end
 if resumeSettings then resumeSettings() end
end
function PickerClosed(token)
 if not pickerRequest or token~=pickerRequest.token then return end
 pickerRequest=nil;os.remove(root..'Savegames\\LevelSelection.txt');if resumeSettings then resumeSettings() end
end
function CloseGame()
 Tooltip(nil,'Hide');hideOutcome()
 if pickerRequest then pickerRequest=nil;os.remove(root..'Savegames\\LevelSelection.txt');bang('!DeactivateConfig',pickerConfig()) end
 SetFocus(false)
end
function OpenDefaultLevels()
 if settingsPending or confirmPending then return end
 if not ready or importPending or pickerRequest then return end
 openConfirm('Load the default level set?', 'default_levels')
end

function Import(source)
 if settingsPending or confirmPending or importPending or pickerRequest or anim or route then return end
 local ok,loaded=pcall(G.load,source)
 local valid=ok and validLevels(loaded) or {}
 if #valid==0 then importStatus('No valid levels in the selected file');return end
 openConfirm('Load '..#valid..' imported levels?', 'import_levels', {valid=valid,filename=collectionFilename(source)})
end

local base64={}
do
 local alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
 for i=1,#alphabet do base64[alphabet:byte(i)]=i-1 end
end
local function decodeLevels(payload)
 if #payload>12*1024*1024 or #payload%4~=0 or not payload:match('^[A-Za-z0-9+/]*=?=?$') then return nil end
 local out={}
 for i=1,#payload,4 do
  local a,b,c,d=payload:byte(i,i+3)
  local x,y,z,w=base64[a],base64[b],base64[c],base64[d]
  if not x or not y then return nil end
  local first=string.char(x*4+math.floor(y/16))
  local second=z and string.char((y%16)*16+math.floor(z/4)) or ''
  local third=w and z and string.char((z%4)*64+w) or ''
  out[#out+1]=first..second..third
 end
 return table.concat(out)
end

saveCollection=function(valid,filename)
 -- Keep each imported collection at its own path for older saved games.
 local prefix=root..'Savegames\\ImportedLevels-'..os.date('!%Y%m%d-%H%M%S')
 local count=0
 local destination
 repeat
  count=count+1
  destination=prefix..'-'..count..'.txt'
  local existing=io.open(destination,'rb')
  if not existing then break end
  existing:close()
 until false
 local file=io.open(destination,'wb')
 if not file then return nil end
 local parts={'RainSokoFilename: '..filename:gsub('[%c]',' ')}
 for _,level in ipairs(valid) do
  parts[#parts+1]=table.concat(level.rows,'\n')
  parts[#parts+1]='Title: '..level.title
  if level.author then parts[#parts+1]='Author: '..level.author end
  if level.comment then parts[#parts+1]='Comment: '..level.comment end
  parts[#parts+1]=''
 end
 local written=file:write(table.concat(parts,'\n'))
 local closed=file:close()
 if not written or not closed then os.remove(destination);return nil end
 return destination
end

function OpenLevels()
 Tooltip(nil,'Hide')
 if settingsPending or confirmPending then return end
 if not ready or importPending or pickerRequest then return end
 if anim or route or pose=='up' or pose=='down' then return end
 held={};queued=nil;idleArmed=false;idlePending=false;timer('MeasureIdleTimer','Stop 1');if pauseSettings then pauseSettings() end
 importPending=true
 bang('!UpdateMeasure','ImportDialog')
 bang('!RunCommand:Run','ImportDialog')
end

function ImportSelected()
 if not importPending then return end
 importPending=false
 local measure=SKIN:GetMeasure('ImportDialog')
 local result=measure and measure:GetStringValue() or ''
 if result=='TOO_LARGE' then if resumeSettings then resumeSettings() end;importStatus('Level file exceeds 8 MiB');return end
 if result=='CANCEL' then if resumeSettings then resumeSettings() end;return end
 local encodedName,encoded=result:match('^OK:([A-Za-z0-9+/=]+):([A-Za-z0-9+/=]*)$')
 local filename=encodedName and decodeLevels(encodedName)
 local decoded=encoded and decodeLevels(encoded)
 if not decoded or not filename or filename=='' then if resumeSettings then resumeSettings() end;importStatus('Could not open level file');return end
 local valid=validLevels(G.parse(decoded))
 if #valid==0 then if resumeSettings then resumeSettings() end;importStatus('No valid levels in the selected file');return end
 openConfirm('Load '..#valid..' imported levels?', 'import_levels', {valid=valid,filename=collectionFilename(filename,filename)})
end

