-- Persistent per-collection history; exact board sequence identity (no filename dependence).
local S={}
function S.key(levels)
 local parts={}
 for _,level in ipairs(levels) do
  parts[#parts+1]=tostring(#level.rows)..':'
  for _,row in ipairs(level.rows) do parts[#parts+1]=#row..':'..row end
 end
 return (table.concat(parts):gsub('.',function(c)return string.format('%02x',c:byte()) end))
end
function S.load(path)
 local f=io.open(path,'rb') or io.open(path..'.bak','rb');local db={}
 if not f then return db end
 for line in f:lines() do
  local key,ids=line:match('^([0-9a-f]+)\t([%d,:]+)%s*$')
  if key then
   local t={}
   for entry in ids:gmatch('[^,]+') do
    local id=entry:match('^(%d+)$') or entry:match('^(%d+):%d+:%d+$')
    if id then t[tonumber(id)]=true end
   end
   db[key]=t
  end
 end
 f:close();return db
end
function S.save(path,db)
 local tmp,bak=path..'.tmp',path..'.bak';local f=io.open(tmp,'wb');if not f then return false end
 local keys={};for key,t in pairs(db) do if next(t) then keys[#keys+1]=key end end;table.sort(keys)
 for _,key in ipairs(keys) do local ids={};for id in pairs(db[key]) do ids[#ids+1]=id end;table.sort(ids);if not f:write(key,'\t',table.concat(ids,','),'\n') then f:close();os.remove(tmp);return false end end
 if not f:close() then os.remove(tmp);return false end
 local old=io.open(path,'rb');if old then old:close();os.remove(bak);if not os.rename(path,bak) then os.remove(tmp);return false end end
 if not os.rename(tmp,path) then if old then os.rename(bak,path) end;os.remove(tmp);return false end
 os.remove(bak);return true
end
return S
