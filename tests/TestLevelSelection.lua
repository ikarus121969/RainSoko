-- Mock Rainmeter: all pages, selection, clipping and small/negative monitor coordinates.
local rawOpen,rawRemove=io.open,os.remove
local tmp=os.tmpname();rawRemove(tmp)
local function norm(s) return (s:gsub('\\','/')):gsub('^@Resources/Savegames/',tmp..'-') end
io.open=function(s,m)return rawOpen(norm(s),m) end
os.remove=function(s)return rawRemove(norm(s)) end
local opts,cmds,shown={}, {}, {}
SKIN={GetVariable=function(_,k) if k=='@' then return '@Resources/' end end}
function SKIN:Bang(c,m,k,v)
 if c=='!SetOption' then opts[m]=opts[m] or {};opts[m][k]=v
 elseif c=='!ShowMeter' then shown[m]=true elseif c=='!HideMeter' then shown[m]=false
 elseif c=='!Move' then cmds.move={tonumber(m),tonumber(k)}
 elseif c=='!CommandMeasure' then cmds.command={m,k,v} end
end
local function run(geometry,n,current,expectedX,expectedY,header,expectedPage)
 local f=assert(io.open('@Resources/Savegames/LevelSelection.txt','wb'))
 f:write('42-1\nRainSoko\n'..current..'\n'..geometry..'\n'..(header or '')..'\n')
 for i=1,n do f:write(i..'\n ##### \n #p$.# \n ##### \n\n') end;f:close()
 dofile('@Resources/Scripts/LevelSelection.lua');Initialize();assert(cmds.move[1]==expectedX and cmds.move[2]==expectedY)
 local pg=expectedPage or math.floor((current-1)/6)+1;assert(opts.Page.Text:find('Page '..pg..' / '..math.ceil(n/6),1,true))
 if header then assert(opts.SolvedCount.Text:find(header=="Solved 1 1,2,3,4,5,6,7" and "7 / 47" or "0 / 47",1,true));if header=="Solved 1 1,2,3,4,5,6,7" then assert(shown.Solved1 and not shown.Solved2) end end
 ChangePage(-999);assert(opts.Label1.Text=='Level 1' or current==1);for i=2,math.ceil(n/6) do ChangePage(1);assert(opts.Label1.Text:find('Level '..((i-1)*6+1),1,true)) end
 assert(shown.Card6==(n%6==0));Choose(1);assert(cmds.command[2]=='PickerSelect("42-1",'..((math.ceil(n/6)-1)*6+1)..')');OnClose();os.remove('@Resources/Savegames/LevelSelection.txt')
end
run('100 100 900 600 0 0 1920 1080',47,17,1010,100)
run('1500 800 400 600 0 0 1920 1080',97,97,1440,520)
run('-1500 100 800 600 -1920 0 1920 1080',47,1,-690,100)
run('0 0 400 300 0 0 400 300',7,1,143,0)
print('Native level selection: 47/97 levels, pagination, selection and four work-area geometries passed')

run("100 100 900 600 0 0 1920 1080",47,17,1010,100,"Solved 1 1,2,3,4,5,6,7",2)
run("100 100 900 600 0 0 1920 1080",47,17,1010,100,"Solved 1 ",1)
print("PASS: first unsolved page and solved marks")

local f=assert(io.open('@Resources/Savegames/LevelSelection.txt','wb'));f:write('42-1\nRainSoko\n1\n100 100 900 600 0 0 1920 1080\nSolved 1 1,3\n');for i=1,7 do f:write(i..'\n ##### \n #p$.# \n ##### \n\n') end;f:close()
dofile('@Resources/Scripts/LevelSelection.lua');Initialize();assert(opts.FrameTop.H=='8' and opts.FrameRight.X=='472' and opts.FrameBottom.Y=='552');CycleFilter();assert(opts.Filter.Text=='Unsolved levels' and opts.Label1.Text=='Level 2' and opts.Page.Text:find('5 levels',1,true) and not shown.Card6);CycleFilter();assert(opts.Filter.Text=='Solved levels' and shown.Solved1 and shown.Solved2 and not shown.Card3);Choose(2);assert(cmds.command[2]=='PickerSelect("42-1",3)');OnClose();os.remove('@Resources/Savegames/LevelSelection.txt')
local f=assert(io.open('@Resources/Savegames/LevelSelection.txt','wb'));f:write('42-2\nRainSoko\n1\n0 0 400 300 0 0 400 300\nSolved 1 \n1\n#####\n#p$.#\n#####\n\n');f:close();dofile('@Resources/Scripts/LevelSelection.lua');Initialize();CycleFilter();CycleFilter();assert(opts.Page.Text=='Page 1 / 1  |  0 levels' and not shown.Card1);ChangePage(1);CycleFilter();assert(shown.Card1);OnClose();os.remove('@Resources/Savegames/LevelSelection.txt');print('PASS: frame, filters, empty results and original level IDs')

