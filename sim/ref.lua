local sc,shots={}, {}; local every=0
for f,l,k in os.getenv('SCRIPT'):gmatch('(%d+)%+(%d+):(%w+)') do sc[#sc+1]={tonumber(f),tonumber(l),k} end
local s=os.getenv('SHOTS'); if s:match('every') then every=tonumber(s:match('%d+')) else for x in s:gmatch('%d+') do shots[tonumber(x)]=true end end
local last=tonumber(os.getenv('LAST')); local n=0; local names={U='Up',D='Down',L='Left',R='Right'}
names['1']='Button 1';names['2']='Button 2'
local fields
sub=emu.add_machine_frame_notifier(function()
  n=n+1
  if not fields then fields={}
    for tag,p in pairs(manager.machine.ioport.ports) do for fn,f in pairs(p.fields) do
      if n==1 and os.getenv('LIST') then print(tag,fn) end
      for k,nm in pairs(names) do if fn:match('^P1 ') and fn:match(nm) then fields[k]=f end end
      if fn:match('Pause') then fields.P=f end end end end
  local on={}; for _,x in ipairs(sc) do if n>=x[1] and n<x[1]+x[2] then for c in x[3]:gmatch('.') do on[c]=true end end end
  for k,f in pairs(fields) do f:set_value(on[k] and 1 or 0) end
  if shots[n] or every>0 and n%every==0 then manager.machine.video:snapshot() ; print('SHOT '..n) end
  if n>=last then manager.machine:exit() end
end)
