-- Actual layout functions on all 550 bundled boards with a simulated host.
local rawOpen,rawDofile=io.open,dofile
local function norm(s) return (s:gsub('\\','/')) end
io.open=function(s,m)return rawOpen(norm(s),m) end
dofile=function(s)return rawDofile(norm(s)) end
local vars={['@']='@Resources/',TileSize='64',ResumeGame='0',AutoSave='0',ThinkPose='0',FootTap='0',Animation='0',UseAnimate='0',CURRENTCONFIGX='1800',CURRENTCONFIGY='950',WORKAREAX='0',WORKAREAY='0',WORKAREAWIDTH='1920',WORKAREAHEIGHT='1040'}
local opts,move={},nil
local meter={GetW=function()return 80 end}
SKIN={GetVariable=function(_,k)return vars[k] end,GetMeter=function()return meter end,GetMeasure=function()return {GetValue=function()return 4 end} end}
function SKIN:Bang(c,m,k,v)
 if c=='!SetVariable' then vars[m]=k elseif c=='!SetOption' then opts[m]=opts[m] or {};opts[m][k]=tonumber(v) or v elseif c=='!Move' then move={tonumber(m),tonumber(k)};vars.CURRENTCONFIGX=m;vars.CURRENTCONFIGY=k end
end
local function up(fn,key) for i=1,200 do local n,v=debug.getupvalue(fn,i);if not n then break end;if n==key then return v,i end end;error(key) end
local G=dofile('@Resources/Scripts/Game.lua');dofile('@Resources/Scripts/RainSoko.lua');Initialize();Ready()
local fit=up(Initialize,'fit');local width=up(fit.position,'skinWidth');local _,ai=up(Undo,'a');local tileFn=fit.apply;local layout=up(tileFn,'logoLayout')
local orig=up(Undo,'a');local count,reduced=0,0;local minTile=64
local areas={{0,0,3440,1400},{0,0,1920,1040},{0,0,1366,728},{0,0,800,560},{-1280,-100,1280,720},{0,0,640,440},{0,0,480,272},{0,0,320,200}}
for _,suffix in ipairs({'I','II','III','IV','V','VI','VII','VIII','IX','X','XI'}) do
 local levels=G.load('@Resources/Levels/DavidWSkinner Sasquatch '..suffix..(suffix=='XI' and '.txt' or '.sok'))
 for id,l in ipairs(levels) do
  local b=G.start(l);debug.setupvalue(Undo,ai,b)
  for _,ar in ipairs(areas) do
   fit.apply(ar);local t=up(tileFn,'tile');local w,h=width(),fit.height()
   assert(w<=ar[3] and h<=ar[4],suffix..' '..id..' '..table.concat(ar,',')..' '..w..'x'..h)
   assert(t>=1 and t<=64);if t<64 then reduced=reduced+1 end;minTile=math.min(t,minTile)
   if t<64 then -- next larger tile must not fit with the chosen chrome
    local _,ti=up(tileFn,'tile');local _,bi=up(tileFn,'badgeWidth');local _,hi=up(tileFn,'badgeHeight');local _,ii=up(tileFn,'badgeInset');local _,gi=up(tileFn,'badgeGap');local n=t+1
    local bt=fit.badgeTile(n);debug.setupvalue(tileFn,ti,n);debug.setupvalue(tileFn,bi,math.floor(bt*1.85+.5));debug.setupvalue(tileFn,hi,math.floor(bt*1.4+.5));debug.setupvalue(tileFn,ii,math.floor(bt/2+.5));debug.setupvalue(tileFn,gi,math.floor(bt/6+.5));layout();assert(width()>ar[3] or fit.height()>ar[4],'not maximum fit');fit.apply(ar)
   end
   vars.CURRENTCONFIGX=tostring(ar[1]+ar[3]-1);vars.CURRENTCONFIGY=tostring(ar[2]+ar[4]-1);move=nil;fit.position();local x,y=tonumber(vars.CURRENTCONFIGX),tonumber(vars.CURRENTCONFIGY);assert(x>=ar[1] and y>=ar[2] and x+w<=ar[1]+ar[3] and y+h<=ar[2]+ar[4]);count=count+1
  end
 end
end
print('PASS: '..count..' fit/position cases, '..reduced..' reductions, smallest tile '..minTile..' px; largest feasible size')
debug.setupvalue(Undo,ai,orig);fit.apply({0,0,3440,1400});assert(up(tileFn,'tile')==64)
-- Actual modal positioning and narrow header, preserving game state.
vars.WORKAREAWIDTH='480';vars.WORKAREAHEIGHT='272';vars.CURRENTCONFIGX='0';vars.CURRENTCONFIGY='0';local b=orig;for _,d in ipairs({'Up','Down','Left','Right'}) do if G.step(b,d) then break end end
local moved=b.pos;local resize=up(CloseSettings,'resizeBoard');resize(64,{0,0,480,272});assert(b.moves==1 and b.pos==moved and #b.history==1);assert(opts.Background.W<=480 and opts.Background.H<=272);assert(opts.Logo.X+opts.Logo.W<=opts.Button0.X-opts.Button0.W/2);assert(opts.Button5.X+opts.Button5.W/2<=opts.Background.W);assert(math.abs(opts.Logo.FontSize-4*opts.ButtonSettings.FontSize)<.001);assert(opts.Button6.W>=102*opts.Button6.FontSize/11+20 and opts.ButtonDefault.W>=155*opts.ButtonDefault.FontSize/11+20);assert(opts.ButtonSettings.X-opts.ButtonSettings.W/2>=opts.Logo.X+opts.Logo.W)
assert(opts.PushesSign.X+opts.PushesSign.W<=opts.BoxesSign.X);assert(opts.LevelSign.X==opts.Background.W-opts.BoxesOnGoalsSign.X-opts.BoxesOnGoalsSign.W)
OpenSettings();assert(opts.SettingsPanel.X>=0 and opts.SettingsPanel.Y>=0);assert(opts.SettingsTile.Text:find('64',1,true));CloseSettings(false);Undo();assert(b.moves==0);Redo();assert(b.moves==1)
-- A hidden meter still contributes its Y coordinate to Rainmeter's window size.
local large={rows={'#####','#@$.#','#   #','#   #','#   #','#   #','#   #','#####'}}
local small={rows={'#####','#@$.#','#####'}}
debug.setupvalue(Undo,ai,G.start(large))
resize(64,{0,0,1920,1040})
local tall=opts.Background.H
OpenSettings()
local panelHeight=tonumber(opts.SettingsPanel.Shape:match('Rectangle 0,0,%d+,(%d+),'))
assert(opts.SettingsPanel.Y==math.floor((tall-panelHeight)/2) and opts.SettingsPanel.Y>0)
assert(opts.SettingsShade.H==tall)
assert(opts.SettingsOK.Y+opts.SettingsOK.H/2<=opts.SettingsPanel.Y+panelHeight)
CloseSettings(false)
assert(opts.SettingsPanel.Y==0 and opts.SettingsOK.Y==0)
assert(opts.Object37.Y>0)
debug.setupvalue(Undo,ai,G.start(small))
resize(64,{0,0,1920,1040})
local short=opts.Background.H
assert(short<tall and opts.Object37.Y==0)
assert(opts.FooterBand.Y==opts.Object11.Y+opts.Object11.H)
assert(short==opts.FrameBottom.Y+opts.FrameBottom.H)
for name,options in pairs(opts) do
 assert((tonumber(options.Y) or 0)<=short,name..' retains a position below the frame')
end
debug.setupvalue(Undo,ai,orig)
resize(64,{0,0,480,272})
print('PASS: shorter level contracts the frame and clears old meter positions')
-- Secondary monitor detection, including negative coordinates.
vars.WORKAREAWIDTH='1920';vars.WORKAREAHEIGHT='1040';vars['WORKAREAX@2']='-1280';vars['WORKAREAY@2']='-100';vars['WORKAREAWIDTH@2']='1280';vars['WORKAREAHEIGHT@2']='720';vars.CURRENTCONFIGX='-1000';vars.CURRENTCONFIGY='0';vars.CURRENTCONFIGWIDTH='600';vars.CURRENTCONFIGHEIGHT='400';local ar=fit.monitor();assert(ar[1]==-1280 and ar[2]==-100 and ar[3]==1280 and ar[4]==720)
print('PASS: narrow header, settings preferred tile, resize preserves undo/redo, negative monitor coordinates')
local validate=up(Initialize,'validLevels')
local validCount=0
for _,suffix in ipairs({'I','II','III','IV','V','VI','VII','VIII','IX','X','XI'}) do
 local list=G.load('@Resources/Levels/DavidWSkinner Sasquatch '..suffix..(suffix=='XI' and '.txt' or '.sok'));assert(#validate(list)==50,suffix);validCount=validCount+#list
end
assert(#validate({{rows={'#####','#@@$#','# . #','#####'}}})==0)
assert(#validate({{rows={'#####','#@$ .','#####'}}})==0)
assert(#validate({{rows={'#####','#@  #','# . #','#####'}}})==0)
assert(#validate({{rows={'#####','#@$$#','# . #','#####'}}})==0)
local logs={};local oldBang=SKIN.Bang
function SKIN:Bang(c,m,k,v) if c=='!Log' then logs[#logs+1]=m end;return oldBang(self,c,m,k,v) end
vars.LevelFile='missing.sok';vars.ResumeGame='0';Initialize();Ready();assert(up(Undo,'a').pos);assert(logs[1]:find('Invalid or missing',1,true))
local prior=io.open;io.open=function(s,m) if s:find('CurrentGame.txt.tmp',1,true) then return nil end;return prior(s,m) end
vars.AutoSave='1';local autosave=up(Undo,'autosave');autosave();autosave();local warnings=0;for _,msg in ipairs(logs) do if msg:find('Autosave failed',1,true) then warnings=warnings+1 end end;assert(warnings==1);vars.AutoSave='0';io.open=prior
print('PASS: '..validCount..' validated original levels, malformed boards, missing collection fallback and single autosave warning')

