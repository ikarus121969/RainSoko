-- Check actual Lua meter positions with a simulated Rainmeter host.
local rawOpen,rawDofile=io.open,dofile
local function norm(s) return (s:gsub('\\','/')) end
io.open=function(s,m) return rawOpen(norm(s),m) end
dofile=function(s) return rawDofile(norm(s)) end
local rows={{'Button0','ButtonChoose','Button1','Button2','Button3','ButtonRedo','Button4','Button5'},{'ButtonSettings','Button6','ButtonDefault'}}
local cases=0
for _,tile in ipairs({32,48,64,96,128}) do
 local vars={['@']='@Resources/',TileSize=tostring(tile),ResumeGame='0',AutoSave='0',ThinkPose='0',FootTap='0',Animation='0',UseAnimate='0'}
 local opts={};local meter={GetW=function()return 80 end}
 SKIN={GetVariable=function(_,k)return vars[k] end,GetMeter=function()return meter end,GetMeasure=function()return {GetValue=function()return 4 end} end}
 function SKIN:Bang(c,m,k,v) if c=='!SetVariable' then vars[m]=k elseif c=='!SetOption' then opts[m]=opts[m] or {};opts[m][k]=tonumber(v) or v end end
 dofile('@Resources/Scripts/RainSoko.lua');Initialize();Ready()
 for i=1,50 do
  local l,b,w=opts.Logo,opts.Background,opts.HeaderWall
  assert(l.X==18 and l.Y==71 and l.W==280 and l.H==66 and l.FontSize==44)
  for n,row in ipairs(rows) do
   local right=l.X+l.W+20
   for _,m in ipairs(row) do local o=opts[m];assert(o.X-o.W/2>=right,m);assert(o.Y-o.H/2==l.Y-l.H/2+40*(n-1));assert(l.FontSize==4*opts.ButtonSettings.FontSize);right=o.X+o.W/2 end
   assert(right==b.W-18)
  end
  assert(opts.ButtonSettings.W==90)
  assert(opts.Button0.FontSize==17 and opts.Button1.FontSize==17 and opts.Button4.FontSize==17 and opts.Button5.FontSize==17)
  assert(opts.Button6.W>=122 and opts.ButtonDefault.W>=175)
  assert(l.InlineSetting2=='Shadow | 2.50 | 3.00 | 3.80 | 22,51,78,130')
  assert(w.Y==l.Y+l.H/2+30)
  assert(opts.LevelSign.Y>w.Y+w.H)
  assert(opts.SolvedNotice.Y>opts.LevelSign.Y+opts.LevelSign.H)
  cases=cases+1;Next(1)
 end
end
print('PASS: '..cases..' header layouts across five tile sizes; no overlap, aligned rows, right edge, divider and badges')

