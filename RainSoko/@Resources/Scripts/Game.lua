local G={}
local directions={'Up','Down','Left','Right'}
local opposite={Up='Down',Down='Up',Left='Right',Right='Left'}

local function neighbor(a,k,dir)
 if not k then return nil end
 if dir=='Up' and k>a.w then return k-a.w end
 if dir=='Down' and k<=a.w*(a.h-1) then return k+a.w end
 if dir=='Left' and (k-1)%a.w~=0 then return k-1 end
 if dir=='Right' and k%a.w~=0 then return k+1 end
end

local function reversePushReach(a,targets,blocked)
 -- Work backward from a destination, including the player's support square.
 local seen,queue={},{}
 for k in pairs(targets) do seen[k]=true;queue[#queue+1]=k end
 local i=1
 while queue[i] do
  for _,dir in ipairs(directions) do
   local from=neighbor(a,queue[i],dir)
   local support=neighbor(a,from,dir)
   if from and support and not seen[from] and a.c[from]=='floor' and a.c[support]=='floor'
      and not (blocked and (blocked[from] or blocked[support])) then
    seen[from]=true;queue[#queue+1]=from
   end
  end
  i=i+1
 end
 return seen
end

local function canPush(a,k,dir,blockers,accessible)
 local dest=neighbor(a,k,dir)
 local support=neighbor(a,k,opposite[dir])
 return dest and support and a.c[dest]=='floor' and a.c[support]=='floor'
  and not blockers[dest] and not blockers[support] and (not accessible or accessible[support])
end

local function walkTree(a,from,blocked)
 local previous,direction,queue={[from]=0},{},{from}
 local i=1
 while queue[i] do
  local k=queue[i]
  for _,dir in ipairs(directions) do
   local n=neighbor(a,k,dir)
   if n and a.c[n]=='floor' and not blocked[n] and not previous[n] then
    previous[n]=k;direction[n]=dir;queue[#queue+1]=n
   end
  end
  i=i+1
 end
 return previous,direction
end

-- A box is reachable if the player can walk to any adjacent floor tile
-- without pushing any box. This deliberately does not require a legal push.
function G.canReachBox(a,box)
 if not a.b[box] then return false end
 local accessible=walkTree(a,a.pos,a.b)
 for _,dir in ipairs(directions) do
  local k=neighbor(a,box,dir)
  if k and accessible[k]~=nil then return true end
 end
 return false
end

local function outcome(a,accessible,markBoxes)
 if G.won(a) then return 'Won' end
 local frozen,deadlock={},false
 for k in pairs(a.b) do
  if not a.goalReach[k] then
   if not markBoxes then return 'Stuck' end
   deadlock=true
  end
  frozen[k]=true
 end
 -- Optimistically remove any box that could move. The boxes left are
 -- mutually blocked even if the player could reach every support square.
 local changed=true
 while changed do
  changed=false
  for k in pairs(frozen) do
   for _,dir in ipairs(directions) do
    if canPush(a,k,dir,frozen) then frozen[k]=nil;changed=true;break end
   end
  end
 end
 for k in pairs(frozen) do
  if not a.goals[k] then
   if not markBoxes then return 'Stuck' end
   deadlock=true
  end
 end

 accessible=accessible or walkTree(a,a.pos,a.b)
 for k in pairs(a.b) do
  for _,dir in ipairs(directions) do
   if canPush(a,k,dir,a.b,accessible) then
    if deadlock then return 'Stuck',frozen end
    return nil
   end
  end
 end
 -- If no first push is possible, walking cannot free any of the boxes.
 if markBoxes then for k in pairs(a.b) do frozen[k]=true end end
 return 'Stuck',markBoxes and frozen or nil
end
function G.parse(text)
 local levels,rows={},{}; local last
 local function flush() if #rows>0 then last={rows=rows,title=tostring(#levels+1)}; levels[#levels+1]=last; rows={} end end
 text=text:gsub('\r\n','\n'):gsub('\r','\n')
 for line in (text..'\n'):gmatch('([^\n]*)\n') do
 line=line:gsub('^\239\187\191','')
 if line:match('^[#@+$%*%. _%-]+$') and line:find('#',1,true) then rows[#rows+1]=line
 else flush(); if last then local k,v=line:match('^(%a+):%s*(.*)$'); if k=='Title' then last.title=v elseif k=='Author' then last.author=v elseif k=='Comment' then last.comment=v end end end
 end; flush(); return levels
end
function G.load(path)
 local f=assert(io.open(path,'rb'))
 local text=f:read(8*1024*1024+1) or ''
 f:close()
 assert(#text<=8*1024*1024,'Level file exceeds 8 MiB')
 local levels=G.parse(text)
 assert(#levels>0,'No levels')
 return levels,text:match('^RainSokoFilename: ([^\r\n]+)')
end
function G.start(l)
 local a={w=0,h=#l.rows,c={},b={},goals={},moves=0,pushes=0,history={},redo={},dir='Down'}
 for _,row in ipairs(l.rows) do a.w=math.max(a.w,#row) end
 for y,row in ipairs(l.rows) do for x=1,a.w do local ch=row:sub(x,x); local k=(y-1)*a.w+x; a.c[k]=ch=='#' and 'wall' or 'outside'; if ch=='@' or ch=='+' then a.pos=k end; if ch=='$' or ch=='*' then a.b[k]=true end; if ch=='.' or ch=='*' or ch=='+' then a.goals[k]=true end end end
 assert(a.pos,'Missing player'); local q={a.pos}; a.c[a.pos]='floor'; local i=1
 while q[i] do local k=q[i]; i=i+1; for _,n in ipairs(G.neighbors(a,k)) do if a.c[n]=='outside' then a.c[n]='floor'; q[#q+1]=n end end end
 local exterior,eq={},{}
 local function outside(k) if a.c[k]=='outside' and not exterior[k] then exterior[k]=true;eq[#eq+1]=k end end
 for x=1,a.w do outside(x);outside((a.h-1)*a.w+x) end
 for y=0,a.h-1 do outside(y*a.w+1);outside((y+1)*a.w) end
 local ei=1;while eq[ei] do for _,k in ipairs(G.neighbors(a,eq[ei])) do outside(k) end;ei=ei+1 end
 for k,c in ipairs(a.c) do if c=='outside' and not exterior[k] then a.c[k]='floor' end end
 for k in pairs(a.b) do assert(a.c[k]=='floor','Box outside') end; for k in pairs(a.goals) do assert(a.c[k]=='floor','Goal outside') end
 a.goalReach=reversePushReach(a,a.goals)
 a.outcome,a.frozen=outcome(a,nil,true)
 return a
end
function G.neighbors(a,k) local t={}; if k>a.w then t[#t+1]=k-a.w end; if k%a.w~=0 then t[#t+1]=k+1 end; if k<=a.w*(a.h-1) then t[#t+1]=k+a.w end; if (k-1)%a.w~=0 then t[#t+1]=k-1 end; return t end
function G.won(a) for k in pairs(a.b) do if not a.goals[k] then return false end end; return true end
function G.step(a,dir,replay)
 -- Earlier saves can contain moves made after a newly recognized deadlock.
 if a.outcome and not replay then return false end
 local k=neighbor(a,a.pos,dir)
 if not k or a.c[k]~='floor' then return false end
 local push=a.b[k]
 local dest=push and neighbor(a,k,dir)
 if push and (not dest or a.c[dest]~='floor' or a.b[dest]) then return false end
 if not replay then a.redo={} end
 local d=k-a.pos
 a.history[#a.history+1]={pos=a.pos,box=push and k or nil,d=d,moveDir=dir,dir=a.dir,deadlockBox=a.deadlockBox}
 if push then a.b[k]=nil;a.b[dest]=true;a.pushes=a.pushes+1 end
 a.pos=k;a.moves=a.moves+1;a.dir=dir
 -- Walking stays within the same reachable region.
 if push then
  local wasStuck=a.outcome=='Stuck'
  a.outcome,a.frozen=outcome(a,nil,true)
  if a.outcome~='Stuck' then
   a.deadlockBox=nil
  elseif not wasStuck or a.deadlockBox==k then
   a.deadlockBox=dest
  end
 end
 return true
end
function G.undo(a)
 local h=table.remove(a.history)
 if not h then return end
 if h.box then a.b[h.box+h.d]=nil;a.b[h.box]=true;a.pushes=a.pushes-1 end
 a.pos=h.pos;a.dir=h.dir;a.moves=a.moves-1
 if h.box then
  a.outcome,a.frozen=outcome(a,nil,true)
  a.deadlockBox=h.deadlockBox
 end
end

-- Undo one logical user action: a single move or all completed steps of a box route.
function G.undoAction(a)
 local last=#a.history
 if last==0 then return 0 end
 local first=a.history[last].undoStart or last
 if first<1 or first>last then first=last end
 local group={}
 for i=first,last do local h=a.history[i];group[#group+1]={direction=h.moveDir,undoStart=h.undoStart} end
 a.redo=a.redo or {};a.redo[#a.redo+1]=group
 for i=last,first,-1 do G.undo(a) end
 return last-first+1
end

function G.redoAction(a)
 local group=a.redo and a.redo[#a.redo];if not group then return 0 end
 local first=#a.history+1
 for _,h in ipairs(group) do
  if not G.step(a,h.direction,true) then
   while #a.history>=first do G.undo(a) end
   return 0
  end
  a.history[#a.history].undoStart=h.undoStart
 end
 table.remove(a.redo);return #group
end

local function appendWalk(route,previous,direction,target)
 local reversed={}
 local k=target
 while previous[k]~=0 do
  reversed[#reversed+1]=direction[k]
  k=previous[k]
 end
 for i=#reversed,1,-1 do route[#route+1]=reversed[i] end
end

local function walkRoute(a,target)
 local previous,direction=walkTree(a,a.pos,a.b)
 local route={}
 if previous[target] then appendWalk(route,previous,direction,target) end
 return route
end

local function expandPushRoute(a,node,blocked)
 local chain,route={},{}
 while node.parent do
  chain[#chain+1]=node
  node=node.parent
 end
 for i=#chain,1,-1 do
  local step=chain[i]
  local parent=step.parent
  blocked[parent.box]=true
  local previous,direction=walkTree(a,parent.player,blocked)
  local support=neighbor(a,parent.box,opposite[step.dir])
  appendWalk(route,previous,direction,support)
  route[#route+1]=step.dir
  blocked[parent.box]=nil
 end
 return route
end

-- Min-heap for the player-move search. The minimum-push search still uses FIFO.
local function addRouteNode(heap,node)
 local i=#heap+1
 while i>1 do
  local parent=math.floor(i/2)
  if heap[parent].cost<=node.cost then break end
  heap[i]=heap[parent];i=parent
 end
 heap[i]=node
end

local function takeRouteNode(heap)
 local first=heap[1]
 local last=table.remove(heap)
 if #heap==0 then return first end
 local i=1
 while i*2<=#heap do
  local child=i*2
  if heap[child+1] and heap[child+1].cost<heap[child].cost then child=child+1 end
  if last.cost<=heap[child].cost then break end
  heap[i]=heap[child];i=child
 end
 heap[i]=last
 return first
end

local function pushCost(previous,support)
 local cost=1
 while previous[support]~=0 do
  support=previous[support];cost=cost+1
 end
 return cost
end

local function boxRoute(a,box,target,fewestMoves,freeGoals)
 local blocked={}
 for k in pairs(a.b) do if k~=box then blocked[k]=true end end
 local found={}
 local reachable=reversePushReach(a,freeGoals or {[target]=true},blocked)
 if not reachable[box] then return found end

 local positions={[box]={[a.pos]=0}}
 local queue={{box=box,player=a.pos,cost=0}}
 local state={w=a.w,h=a.h,c=a.c,b=blocked,goals=a.goals,goalReach=a.goalReach}
 local i=1
 while queue[i] do
  local node=fewestMoves and takeRouteNode(queue) or queue[i]
  if node.box==target then return expandPushRoute(a,node,blocked) end
  blocked[node.box]=true
  state.pos=node.player
  local accessible=walkTree(a,node.player,blocked)
  if node.cost==positions[node.box][node.player] and (not node.parent or not outcome(state,accessible)) then
   for _,dir in ipairs(directions) do
    local dest=neighbor(a,node.box,dir)
    if reachable[dest] and canPush(a,node.box,dir,blocked,accessible) then
     if freeGoals and freeGoals[dest] then
      found[dest]=true;freeGoals[dest]=nil
      if not next(freeGoals) then return found end
     end
     local nextNode={box=dest,player=node.box,parent=node,dir=dir}
     if dest==target and not fewestMoves then
      blocked[node.box]=nil
      return expandPushRoute(a,nextNode,blocked)
     end
     positions[dest]=positions[dest] or {}
     local cost=node.cost+1
     if fewestMoves then
      local support=neighbor(a,node.box,opposite[dir])
      cost=node.cost+pushCost(accessible,support)
     end
     local prior=positions[dest][node.box]
     if (dest==target or a.goalReach[dest]) and (not prior or cost<prior) then
      positions[dest][node.box]=cost
      nextNode.cost=cost
      if fewestMoves then addRouteNode(queue,nextNode) else queue[#queue+1]=nextNode end
     end
    end
   end
  end
  blocked[node.box]=nil
  if not fewestMoves then i=i+1 end
 end
 return found
end

-- Search all free goals in one pass, with other boxes held in place.
function G.reachableGoals(a,box)
 if a.outcome or not a.b[box] then return {} end
 local free={}
 for goal in pairs(a.goals) do if not a.b[goal] then free[goal]=true end end
 if not next(free) then return {} end
 return boxRoute(a,box,nil,false,free)
end

local function clearPushLine(a,box,target,dir)
 local k=box
 repeat
  k=neighbor(a,k,dir)
  if not k or a.c[k]~='floor' or a.b[k] then return false end
 until k==target
 return true
end

function G.mouseRoute(a,target,selectedBox,fewestMoves)
 if a.outcome or a.c[target]~='floor' then return nil end
 if a.b[target] then return {},target end
 if selectedBox and a.b[selectedBox] then return boxRoute(a,selectedBox,target,fewestMoves) end
 if target==a.pos then return {} end
 local dx=(target-1)%a.w-(a.pos-1)%a.w
 local dy=math.floor((target-1)/a.w)-math.floor((a.pos-1)/a.w)
 local dir
 if dx==0 and dy~=0 then dir=dy<0 and 'Up' or 'Down' end
 if dy==0 and dx~=0 then dir=dx<0 and 'Left' or 'Right' end
 local box=dir and neighbor(a,a.pos,dir)
 local adjacent,count=nil,0
 for _,d in ipairs(directions) do
  local k=neighbor(a,a.pos,d)
  if k and a.b[k] then
   adjacent=k;count=count+1
  end
 end
 if count>1 and box and a.b[box] and clearPushLine(a,box,target,dir) then
  return boxRoute(a,box,target)
 end
 if box and a.b[box] then return boxRoute(a,box,target) end
 if count==1 then
  local route=boxRoute(a,adjacent,target)
  if #route>0 then return route end
 end
 local route=walkRoute(a,target)
 return route
end
-- Project the selected box only, without modifying the live board.
function G.boxPath(a,steps,box,target)
 local occupied={};for k in pairs(a.b) do occupied[k]=true end
 local player=a.pos;local points={box}
 for _,dir in ipairs(steps) do
  local k=neighbor(a,player,dir)
  if not k or a.c[k]~='floor' then return nil end
  if occupied[k] then
   local dest=neighbor(a,k,dir)
   if not dest or a.c[dest]~='floor' or occupied[dest] then return nil end
   occupied[k]=nil;occupied[dest]=true
   if k==box then box=dest;points[#points+1]=box end
  end
  player=k
 end
 if box~=target or #points<2 then return nil end
 return points
end
return G
