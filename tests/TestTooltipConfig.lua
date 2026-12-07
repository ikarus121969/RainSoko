-- Verify that each hover's Show/Hide pair refers to an actual Rainmeter plugin measure.
local function parse(path)
 local sections,current={}
 local file=assert(io.open(path,'r'))
 for line in file:lines() do
  local name=line:match('^%[([^%]]+)%]%s*$')
  if name then
   assert(not sections[name],name)
   current={};sections[name]=current
  else
   local key,value=line:match('^([^=]+)=(.*)$')
   if key then
    assert(current,'Option outside a section: '..key)
    current[key]=value
   end
  end
 end
 file:close()
 return sections
end
local ini=parse('RainSoko.ini')
local style=assert(parse('@Resources/TooltipStyle.inc').Variables)
assert(ini.Variables['@Include']=='#@#TooltipStyle.inc')
assert(style.ButtonTipFontColor=='255,255,255,255')
assert(style.ButtonTipSolidColor=='54,89,67,255')
assert(style.ButtonTipStrokeColor=='35,60,45,255')
assert(style.ButtonTipNoFade=='1')
assert(ini.Button0.Text==[=[[\x2B05]]=])
assert(ini.Button1.Text==[=[[\x2B95]]=])
assert(ini.Button4.Text==[=[[\xE74E]]=])
assert(ini.Button5.Text==[=[[\xE838]]=])
assert(ini.ButtonSettings.Text==[=[[\xE713]  Settings]=])
assert(ini.ButtonSettings.InlineSetting=='Face | Segoe MDL2 Assets')
local count=0
for name,button in pairs(ini) do
 if name:match('^Button') and button.LeftMouseUpAction then
  local tipName='Tip'..name
  assert(button.MouseOverAction:find("Tooltip('"..tipName.."','Show')",1,true),name)
  assert(button.MouseLeaveAction:find("Tooltip('"..tipName.."','Hide')",1,true),name)
  assert(not button.ToolTipText,name)
  local tip=assert(ini[tipName],tipName)
  assert(tip.Measure=='Plugin' and tip.Plugin=='ToolTip' and #tip.Text>0,tipName)
  for key in pairs(style) do assert(tip[key:sub(10)]=='#'..key..'#',tipName..' '..key) end
  count=count+1
 end
end
assert(count==11)
print('PASS: all 11 header buttons bind to declared ToolTip measures with a shared style')

local timers=0
for name,measure in pairs(ini) do
 assert(measure.Plugin~='ActionTimer',name)
 if measure.Measure=='ActionTimer' then
  assert(measure.ActionList1,name)
  timers=timers+1
 end
end
assert(timers==6)
print('PASS: all six timers use the built-in Rainmeter ActionTimer measure')
