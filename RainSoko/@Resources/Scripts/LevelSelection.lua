-- Native Rainmeter paginated picker; preview bitmaps are produced locally in Lua.
local root,parent,token,current,entries,page,scale,geo,closed,images
local solved,firstUnsolved,solvedCount
local allEntries,filter
local function bang(...) SKIN:Bang(...) end
local function opt(m,k,v) bang('!SetOption',m,k,tostring(v)) end
local function le(n,k) local t={} for i=1,k do t[i]=string.char(n%256);n=math.floor(n/256) end return table.concat(t) end
local function bmp(path,rows)
 local cols=0;for _,r in ipairs(rows) do cols=math.max(cols,#r) end
 local n=math.max(1,math.min(18,math.floor(math.min(208/math.max(1,cols),102/math.max(1,#rows)))))
 local w,h=math.max(1,cols*n),math.max(1,#rows*n);local pix={}
 local function color(r,g,b) return string.char(b,g,r) end
 local bg,floor,brick,mortar,wood,dark,green,blue,skin=color(245,237,188),color(181,176,160),color(161,65,46),color(110,46,34),color(193,143,80),color(113,76,45),color(66,140,75),color(42,91,155),color(238,193,142)
 for y=0,h-1 do pix[y]={};for x=0,w-1 do pix[y][x]=bg end end
 local function put(x,y,c) if x>=0 and x<w and y>=0 and y<h then pix[y][x]=c end end
 for ry,row in ipairs(rows) do for rx=1,#row do
  local ch=row:sub(rx,rx);local ox,oy=(rx-1)*n,(ry-1)*n
  for yy=0,n-1 do for xx=0,n-1 do
   local c=bg;local u,v=(xx+.5)/n,(yy+.5)/n;local d=(u-.5)^2+(v-.5)^2
   if ch=='#' or ch:match('[A-O]') then
    local mask=ch=='#' and 15 or ch:byte()-64
    local function bit(i) return math.floor(mask/i)%2==1 end
    if ch=='#' or (bit(1) and u<.5 and v<.5) or (bit(2) and u>=.5 and v<.5) or (bit(4) and u>=.5 and v>=.5) or (bit(8) and u<.5 and v>=.5) then c=(yy%math.max(2,math.floor(n/3))==0 or xx==0) and mortar or brick end
   elseif ch~=' ' then
    c=(xx==0 or yy==0) and color(158,153,140) or floor
    if ch=='g' or ch=='*' or ch=='@' then if d<.11 then c=green end end
    if ch=='$' or ch=='*' then if u>.08 and u<.92 and v>.08 and v<.92 then c=(u<.18 or u>.82 or v<.18 or v>.82 or math.abs(u-v)<.10 or math.abs(u+v-1)<.10) and (ch=='*' and green or dark) or wood end end
    if ch=='p' or ch=='@' then if (u-.5)^2+(v-.28)^2<.055 then c=skin elseif u>.23 and u<.77 and v>.43 and v<.9 then c=blue end end
   end
   put(ox+xx,oy+yy,c)
  end end
 end end
 local stride=math.ceil(w*3/4)*4;local data={}
 for y=h-1,0,-1 do local line={};for x=0,w-1 do line[#line+1]=pix[y][x] end;data[#data+1]=table.concat(line)..string.rep('\0',stride-w*3) end
 local f=assert(io.open(path,'wb'));assert(f:write('BM'..le(54+stride*h,4)..le(0,4)..le(54,4)..le(40,4)..le(w,4)..le(h,4)..le(1,2)..le(24,2)..le(0,4)..le(stride*h,4)..le(0,4)..le(0,4)..le(0,4)..le(0,4)..table.concat(data)));assert(f:close());return w,h
end
local function pos(m,x,y,w,h)
 opt(m,'X',math.floor(x*scale+.5));opt(m,'Y',math.floor(y*scale+.5));if w then opt(m,'W',math.max(1,math.floor(w*scale+.5))) end;if h then opt(m,'H',math.max(1,math.floor(h*scale+.5))) end
end
local function font(m,n) opt(m,'FontSize',math.max(1,math.floor(n*scale+.5))) end
local function show(m,yes) bang(yes and '!ShowMeter' or '!HideMeter',m) end
local function draw()
 local count=math.max(1,math.ceil(#entries/6))
 opt('Page','Text',string.format('Page %d / %d  |  %d levels',page,count,#entries));opt('SolvedCount','Text',string.format('%d / %d solved',solvedCount,#allEntries));opt('Filter','Text',filter);opt('Prev','FontColor',page>1 and '69,59,41' or '155,145,116');opt('Next','FontColor',page<count and '69,59,41' or '155,145,116')
 for i=1,6 do
  local e=entries[(page-1)*6+i];local box='Card'..i;local pic='Preview'..i;local label='Label'..i
  if e then
   local x=12+((i-1)%2)*234;local y=58+math.floor((i-1)/2)*150
   local file=root..'Savegames\\LevelPreview-'..token..'-'..e.id..'.bmp'
   if not images[file] then local ok,w,h=pcall(bmp,file,e.rows);if ok then images[file]={w,h} else bang('!Log','[RainSoko] Preview failed: '..tostring(w),'Error') end end
   opt(box,'SolidColor',e.id==current and '204,225,172,255' or '231,218,165,255');opt(label,'Text','Level '..e.id..(e.id==current and '  (current)' or ''));local size=images[file]
   if size then local w,h=size[1],size[2];pos(pic,x+(222-w)/2,y+22+(102-h)/2,w,h);opt(pic,'ImageName',file);show(pic,true) else show(pic,false) end
   show(box,true);show(label,true);show('Solved'..i,solved[e.id]==true)
  else show(box,false);show(pic,false);show(label,false);show('Solved'..i,false) end
 end
 bang('!UpdateMeter','*');bang('!Redraw')
end
function Initialize()
 root=SKIN:GetVariable('@');closed=false;images={};entries={}
 local f=io.open(root..'Savegames\\LevelSelection.txt','rb');if not f then return end
 token=f:read('*l');parent=f:read('*l');current=tonumber(f:read('*l'));local line=f:read('*l') or '';geo={};for v in line:gmatch('%-?%d+') do geo[#geo+1]=tonumber(v) end;local header=f:read('*l') or '';local flag,ids=header:match('^Solved ([01]) (.*)$');solved={};firstUnsolved=flag=='1';for entry in (ids or ''):gmatch('[^,]+') do local id=tonumber(entry);if id then solved[id]=true end end
 local e
 for l in f:lines() do l=l:gsub('\r$','');if l=='' then if e then entries[#entries+1]=e;e=nil end elseif not e then local id=tonumber(l);if id then e={id=id,rows={}} end else e.rows[#e.rows+1]=l end end
 if e then entries[#entries+1]=e end;f:close()
 if not token or not parent or #geo~=8 or #entries==0 then return end
 allEntries=entries;filter="All levels";page=1;solvedCount=0;local first
 for i,v in ipairs(entries) do if v.id==current then page=math.floor((i-1)/6)+1 end;if solved[v.id] then solvedCount=solvedCount+1 elseif not first then first=i end end
 if firstUnsolved and first then page=math.floor((first-1)/6)+1 end
 scale=math.min(1,geo[7]/480,geo[8]/560);local w,h=math.floor(480*scale+.5),math.floor(560*scale+.5)
 pos('Background',0,0,480,560);pos('FrameTop',0,0,480,8);pos('FrameBottom',0,552,480,8);pos('FrameLeft',0,8,8,544);pos('FrameRight',472,8,8,544);pos('Filter',240,40,155,24);font('Filter',10);pos('Title',12,10);font('Title',15);pos('SolvedCount',420,15);font('SolvedCount',11);pos('Close',451,24,34,32);font('Close',13);pos('Page',240,525);font('Page',11);pos('Prev',54,529,84,38);font('Prev',11);pos('Next',426,529,84,38);font('Next',11)
 for i=1,6 do local x=12+((i-1)%2)*234;local y=58+math.floor((i-1)/2)*150;pos('Card'..i,x,y,222,144);pos('Label'..i,x+111,y+4);font('Label'..i,11);pos('Solved'..i,x+207,y+13,22,22);font('Solved'..i,13) end
 draw();local x=math.max(geo[5],math.min(geo[1]+geo[3]+10,geo[5]+geo[7]-w));local y=math.max(geo[6],math.min(geo[2],geo[6]+geo[8]-h));bang('!Move',tostring(x),tostring(y));bang('!Show');bang('!CommandMeasure','Game',string.format('PickerReady(%q)',token),parent)
end
function Update() if not page and not closed then Cancel() end;return 0 end
function ChangePage(d) if page then page=math.max(1,math.min(math.max(1,math.ceil(#entries/6)),page+d));draw() end end
function CycleFilter()
 if not page or closed then return end
 filter=filter=='All levels' and 'Unsolved levels' or filter=='Unsolved levels' and 'Solved levels' or 'All levels'
 entries={};for _,e in ipairs(allEntries) do if filter=='All levels' or (filter=='Solved levels' and solved[e.id]) or (filter=='Unsolved levels' and not solved[e.id]) then entries[#entries+1]=e end end
 page=1;draw()
end
function Choose(i) local e=page and entries[(page-1)*6+i];if e and not closed then closed=true;bang('!CommandMeasure','Game',string.format('PickerSelect(%q,%d)',token,e.id),parent) end end
function Cancel() if not closed then closed=true;if parent and token then bang('!CommandMeasure','Game',string.format('PickerClosed(%q)',token),parent) end;bang('!DeactivateConfig') end end
function OnClose() if not closed and parent and token then bang('!CommandMeasure','Game',string.format('PickerClosed(%q)',token),parent) end;closed=true;for file in pairs(images or {}) do os.remove(file) end end
