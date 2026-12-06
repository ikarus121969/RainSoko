-- Lua mock; does not execute Windows UI or Animate DLL.
local rawOpen,rawDofile,rawRemove,rawRename=io.open,dofile,os.remove,os.rename
local prefix=os.tmpname();rawRemove(prefix)
local function norm(s) return (s:gsub('\\','/')) end
local files={}
local function path(s)
 s=norm(s);local mapped,n=s:gsub('^@Resources/Savegames/',prefix..'-');if n>0 then files[mapped]=true end;return mapped
end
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
local S=dofile('@Resources/Scripts/SolvedLevels.lua')
local source=prefix..'-source.txt';local source2=prefix..'-source2.txt'
local rows={'#######','#-----#','#-@$.##','#-----#','#######'}
local rows2={'########','#------#','#-@$.--#','#------#','########'}
local function put(path,rows) local f=assert(rawOpen(path,'wb'));f:write(table.concat(rows,'\n')..'\n');f:close() end
put(source,rows);put(source2,rows2)
local function boot() dofile('@Resources/Scripts/RainSoko.lua');Initialize();Ready();SetFocus(true) end
local function imp(path) Import(path);assert(shown.ConfirmPanel);ConfirmYes();for i=1,4 do Update() end end
local file='@Resources/Savegames/SolvedLevels.txt'
local k1=S.key(G.load(source));local k2=S.key(G.load(source2));assert(k1~=k2)
local legacy=assert(io.open(file,'wb'));legacy:write('aabb\t1:10:2,2\n');legacy:close()
assert(S.load(file).aabb[1]==true and S.load(file).aabb[2]==true)
boot();imp(source);assert(not shown.SolvedNotice);KeyDown('Right');KeyUp('Right');assert(shown.SolvedNotice);assert(S.load(file)[k1][1]==true);Undo();assert(shown.SolvedNotice);Redo();assert(shown.SolvedNotice);Restart();assert(shown.SolvedNotice)
imp(source2);assert(not shown.SolvedNotice);KeyDown('Right');KeyUp('Right');assert(shown.SolvedNotice);assert(S.load(file)[k2][1]);boot();imp(source);assert(shown.SolvedNotice)
OpenSettings();assert(opts.SettingsClearSolved.Text:find('1 / 1',1,true));ClearSolvedHistory();assert(shown.ConfirmPanel);ConfirmNo();assert(S.load(file)[k1][1]);OpenSettings();ClearSolvedHistory();ConfirmYes();assert(not shown.SolvedNotice);local db=S.load(file);assert(not db[k1] and db[k2][1]);imp(source2);assert(shown.SolvedNotice)
print('PASS: real win, undo, restart, exact collection identity, reimport, refresh, scoped clear and cancel')
local saved=assert(io.open(file,'rb'));local data=saved:read('*a');saved:close()
assert(data:find('aabb\t1,2\n',1,true) and not data:find(':',1,true))
rawRemove(source);rawRemove(source2);for name in pairs(files) do rawRemove(name) end

