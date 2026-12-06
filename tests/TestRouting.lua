-- The shortest path for the player can use more pushes.
local G=dofile('@Resources/Scripts/Game.lua')
local rows={
 '#########',
 '#-------#',
 '#-@-----#',
 '#---##--#',
 '#-------#',
 '#---.$#-#',
 '#-------#',
 '#########'
}
local function solve(preference,moves,pushes)
 local board=G.start({rows=rows})
 local box,goal=next(board.b),next(board.goals)
 local route=G.mouseRoute(board,goal,box,preference)
 assert(#route==moves)
 assert(board.moves==0 and board.b[box])
 for _,direction in ipairs(route) do assert(G.step(board,direction)) end
 assert(board.outcome=='Won' and board.pushes==pushes and board.moves==moves)
end
solve(nil,26,5)
solve(false,26,5)
solve(true,24,7)
print('PASS: fewest pushes (5 pushes, 26 moves) and fewest player moves (7 pushes, 24 moves)')
