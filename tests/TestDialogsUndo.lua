-- Lua mock; does not execute Windows UI or Animate DLL.
local rawOpen,rawDofile,rawRemove,rawRename=io.open,dofile,os.remove,os.rename
local prefix=os.tmpname();rawRemove(prefix)
local function norm(s) return (s:gsub('\\','/')) end
local function path(s) s=norm(s);return (s:gsub('^@Resources/Savegames/',prefix..'-')) end
io.open=function(s,m)return rawOpen(path(s),m) end
os.remove=function(s)return rawRemove(path(s)) end
os.rename=function(s,t)return rawRename(path(s),path(t)) end
dofile=function(s)return rawDofile(norm(s)) end
local vars={['@']='@Resources/',CURRENTCONFIG='RainSoko',CURRENTCONFIGX='0',CURRENTCONFIGY='0',WORKAREAX='0',WORKAREAY='0',WORKAREAWIDTH='1920',WORKAREAHEIGHT='1080',ResumeGame='0',AutoSave='0',ThinkPose='0',FootTap='0',Animation='0',UseAnimate='1',LevelFile='DavidWSkinner Sasquatch I.sok'}
local opts,shown,cmds={},{},{};local result='CANCEL';local meter={GetW=function()return 80 end}
SKIN={GetVariable=function(_,k)return vars[k] end,GetMeter=function()return meter end,GetMeasure=function()return {GetValue=function()return 4 end,GetStringValue=function()return result end} end}
function SKIN:Bang(c,m,k,v)
 if c=='!SetVariable' then vars[m]=k elseif c=='!SetOption' then opts[m]=opts[m] or {};opts[m][k]=v elseif c=='!ShowMeter' then shown[m]=true elseif c=='!HideMeter' then shown[m]=false elseif c=='!CommandMeasure' then cmds[#cmds+1]={m,k} end
end
local function up(fn,key) for i=1,100 do local n,v=debug.getupvalue(fn,i);if not n then break end;if n==key then return v end end;error(key) end
local G=dofile('@Resources/Scripts/Game.lua')
local rows={'########','#------#','#-@$---#','#------#','#----.-#','########'}
local b=G.start({rows=rows});local old=b.pos;local box=next(b.b);local steps=assert(G.mouseRoute(b,old,box));assert(#steps>1);assert(G.boxPath(b,steps,box,old));for _,d in ipairs(steps) do assert(G.step(b,d));b.history[#b.history].undoStart=1 end;assert(b.b[old]);assert(G.undoAction(b)==#steps);assert(b.pos==old and b.b[box] and b.moves==0 and b.pushes==0)
assert(G.step(b,'Right'));assert(G.undoAction(b)==1 and b.pos==old and b.b[box] and b.moves==0 and b.pushes==0)
for i=1,math.min(3,#steps) do assert(G.step(b,steps[i]));b.history[#b.history].undoStart=1 end;G.undoAction(b);assert(b.pos==old and b.b[box] and b.moves==0)
print('Selected box to player square, single push undo, full and partial route undo passed')
dofile('@Resources/Scripts/RainSoko.lua');Initialize();Ready();SetFocus(true)
local function board()return up(Undo,'a') end
-- Undo references a directly. Default confirmation must not launch an external helper.
local before=board();local first=#cmds;OpenDefaultLevels();assert(shown.ConfirmPanel);ConfirmNo();assert(board()==before and not shown.ConfirmPanel)
OpenDefaultLevels();ConfirmYes();assert(board()~=before and not shown.ConfirmPanel)
for i=first+1,#cmds do assert(cmds[i][1]~='LevelPicker','external default dialog') end
OpenLevelPicker();local f=assert(io.open('@Resources/Savegames/LevelSelection.txt','rb'));local token=f:read('*l');f:close();assert(token);PickerReady(token);PickerSelect(token,2);assert(shown.ConfirmPanel);local prev=board();ConfirmYes();assert(board()~=prev and not shown.ConfirmPanel)
local source=prefix..'-source.txt';local f=assert(rawOpen(source,'wb'));f:write(table.concat(rows,'\n')..'\n');f:close();Import(source);assert(shown.ConfirmPanel);prev=board();ConfirmNo();assert(board()==prev);Import(source);ConfirmYes();assert(board().w==8 and board().pos==old)
-- Verify grouped history survives save/load using the actual Lua persistence functions.
local live=board();for _,d in ipairs(steps) do assert(G.step(live,d));live.history[#live.history].undoStart=1 end;Save();Load();assert(board().b[old] and board().history[#steps].undoStart==1);Undo();assert(board().pos==old and board().b[box] and board().moves==0 and board().pushes==0)
print('Default, picker, import confirm/cancel; save/load grouped undo passed')
-- An animated push writes its destination directly, outside the full render.
vars.Animation='1'
for _=1,3 do Update() end
KeyDown('Right');KeyUp('Right')
assert(board().b[box+1])
Finish(up(Finish,'motionToken'))
assert(shown['Object'..(box+1)] and shown.Tile38)
local oldCollection=up(Load,'path')
OpenLevels()
result='OK:TmV1ZSBSw6R0c2VsLnhzYg==:IyMjIyMjIyMKI0AqLSQuLSMKIy0tLS0tLSMKIyMjIyMjIyMK'
ImportSelected();assert(shown.ConfirmPanel);ConfirmYes()
assert(board().h==4 and board().moves==0 and board().pushes==0)
assert(not shown['Object'..(box+1)] and not shown.Tile38 and not shown.Object43)
assert(not shown.MovingBox and not shown.BoxPath and not shown.BoxPathTarget)
assert(opts.BoxesCount.Text=='2' and opts.BoxesOnGoalsCount.Text=='1 | 50%')
assert(opts.Info.Text=='Neue Rätsel.xsb' and not opts.Status.Text:find('Imported',1,true))
local newCollection=up(Load,'path')
Save();Load()
assert(opts.Info.Text=='Neue Rätsel.xsb' and opts.BoxesOnGoalsCount.Text=='1 | 50%')
os.remove(oldCollection);os.remove(newCollection)
print('Animated box, old goal and wall cleared; fresh box counts and original UTF-8 filename survive reload')
rawRemove(source);os.remove('@Resources/Savegames/ManualGame.txt')

