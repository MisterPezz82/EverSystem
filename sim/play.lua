-- The launcher on MAME's Mega Drive, with the real FPGA code answering for the cartridge
local m=manager.machine; local env=function(n,d) return os.getenv(n) or d end
local RQ=assert(io.open(env('REQ'),'wb')); local RS=assert(io.open(env('RSP'),'rb')); RQ:setvbuf('full',65536)
local s=m.devices[':maincpu'].spaces['program']; local n,LAST,EVERY,FROM=0,tonumber(env('FRAMES')),tonumber(env('EVERY','30')),tonumber(env('FROM','0'))
local function safe(f) return function(...) local r=table.pack(pcall(f,...)); if not r[1] then print('SCRIPT ERROR '..tostring(r[2])); m:exit(); return end return table.unpack(r,2) end end
local function clk() local t=m.time; return t.seconds*42968750+t.attoseconds//23272727273 end
local LT=os.getenv('MD') and 1.2072080174385/60/313 or 1.00128927/60/262; local function ln() local t=m.time; return math.floor((t.seconds+t.attoseconds/1e18)/LT)%(os.getenv('MD') and 313 or 262) end
local dmak,went,reads,quiet=-1,nil,0,false; T={}
local function rd(a) local c=clk(); RQ:write(string.pack('<c1I8I4I2I2',c==dmak and 'D' or 'R',c,a,0,0)); RQ:flush(); reads=reads+1; return (string.unpack('<I2',RS:read(2))) end
T[1]=s:install_read_tap(0x3e0000,0x3e007f,'regs',safe(function(a) return rd(a) end))
if os.getenv('WHY') then T[20]=s:install_read_tap(0x3e000a,0x3e000b,'gl',function(a,d,m2) HB=HB or {}; HB[#HB+1]=string.format('%d:%d',ln()-(BASE or 0),d); if #HB>400 then table.remove(HB,1) end end)
T[21]=s:install_write_tap(0x3e0014,0x3e0015,'sy',function(a,d) if went then WR=(WR or '')..string.format(' %x@%d.%d',d,n,ln()-(BASE or 0)); WR=WR:sub(-120); if n==252 or n==253 then print('WHY '..WR..' | '..table.concat(HB or {},' ',math.max(1,#(HB or {})-60))) end; HB={} end end) end
-- Trace palette words at the cartridge boundary, including CPU copies.
local colours={}
local crIndex=nil
local cpuWords={}
T[12]=s:install_write_tap(0xc00000,0xc00003,'cram_data',safe(function(a,d)
  if not crIndex then return end
  cpuWords[crIndex]=string.format('%03x',d)
  if crIndex==31 and colours[31] then
    if table.concat(cpuWords,'',0,31)~=table.concat(colours,'',0,31) then print('ERROR CRAM mismatch '..n) end
    print('CPUCRAM '..n..' '..ln())
    crIndex=nil
  else crIndex=crIndex+1 end
end))
local lastctrl=nil
local function colour_read(a)
  local value=rd(a)
  -- A full scroll-table DMA has no trailing CPU scroll writes. Count
  -- the last word actually transferred, including the 16-line inset.
  if dmak==clk() and scrollTop and a>=0x307000 and a<0x307380 and (a&3)==2 then
    TOPL=math.max(TOPL,scrollTop+(a-0x307000)//4)
  end
  if a==0x31a000 then LEGACY=true end
  if a>=0x306200 and a<=0x306246 then
    local k=(a-0x306200)//2
    if k==0 then colours={} end
    colours[k]=string.format('%03x',value)
    if k==35 and colours[31] then
      print('PALETTE '..n..' '..ln()..' '..table.concat(colours,'',0,31))
    end
  end
  return value
end
T[2]=s:install_read_tap(0x300000,0x31ffff,'window',safe(colour_read))
LEAD={999,0,0}; TOPL=0; SHORT=0; local on={999,-1}; local off={999,-1}; local shut=false
T[3]=s:install_write_tap(0x3e0000,0x3e007f,'regw',safe(function(a,d) if a==0x3e0004 then went=n; print('GAME STARTS frame '..n) end if went and a==0x3e0014 then if ((d&4)~=0)~=(os.getenv('MD')=='megadriv') then print('ERROR wrong standard '..n) end; local v=ln(); BASE=BASE or v; if math.abs(v-BASE)>2 then print('SYNC frame '..n..' at '..(v-BASE)..' last '..tostring(ONV)) end end if a==0x3e0008 then print('MODE '..string.format('%x',d)) end
  RQ:write(string.pack('<c1I8I4I2I2','W',clk(),a,d,3)) end))
function CNT() return s:read_u16(0xffff00)*0 end
local function vl() return s:read_u16(0xc00008)>>8 end
T[4]=s:install_write_tap(0xc00004,0xc00007,'ctl',safe(function(a,d) if went and lastctrl==0xc000 and d==0 and colours[31] then crIndex=0; cpuWords={} else crIndex=nil end
  if d==0x83 then
    scrollTop=lastctrl==0x7440 and 16 or (lastctrl==0x7400 and 0 or nil)
  end
  lastctrl=d
  if false then io.write(string.format('%x ',d)); io.stdout:flush() end; if (d&0xff80)==0x80 or (d&0xfffc)==0x80 then dmak=clk(); DM=(DM or 0)+1 end
  if went and n>went+3 and (d==0x8154 or d==0x8114) then local y=vl(); if y>1 and y<205 then print('SWITCH frame '..n..' line '..y..(d==0x8154 and ' on' or ' off')..' game '..CNT()) end end
  if went and n>went+3 then
    if d>=0x7400 and d<=0x7780 and vl()<=204 then local y,t=vl(),(d-0x7400)//4; if t-y<LEAD[1] then LEAD={t-y,y,n} end; TOPL=math.max(TOPL,t) end if d==0x8154 or d==0x8114 then ONV=(ONV2 or '')..string.format(' %x@%d.%d',d,n,ln()-(BASE or 0)); ONV2=ONV:sub(-60) end if BASE and d&0xffff==0x80 and CR1 and CR1&0xc000==0xc000 then local v=ln()-BASE; if v<0 then v=v+(os.getenv('MD') and 313 or 262) end; v=v+(TALLB or 207); CL=CL or {}; CL[v]=(CL[v] or 0)+1 end; CR1=d if d==0x8154 and BASE and (vl()<16 or vl()>250) then local t=m.time; local x=(t.seconds+t.attoseconds/1e18)/LT; local c=math.floor((x-math.floor(x))*488); ONC=ONC or {}; local k=vl()..'+'..(c//40*40); ONC[k]=(ONC[k] or 0)+1 end if d==0x8154 and vl()>20 and vl()<200 then print('LATE frame '..n..' line '..vl()) end local t=d==0x8154 and on or d==0x8114 and off; if t then local y=vl(); t[1]=math.min(t[1],y); t[2]=math.max(t[2],y) end end end))
local cpu=m.devices[':maincpu']; T[9]=s:install_read_tap(0x8,0xff,'vec',safe(function(a) if n>1 and not CR and a~=0x78 and a~=0x7a and a~=0x70 then CR=true; local sp=cpu.state['SP'].value&0xffffff; local l=''; print(string.format('VEC %x pc %x sp %x',a,cpu.state['CURPC'].value,sp)); io.stdout:flush(); for i=0,-1 do l=l..string.format(' %04x',s:read_u16((sp+i)&0xfffffe)) end; print(string.format('CRASH frame %d vector %x pc %x stack%s',n,a,cpu.state['CURPC'].value,l)) end end))
local sc={}; for f,l,k in env('SCRIPT',''):gmatch('(%d+)%+(%d+):(%w+)') do sc[#sc+1]={tonumber(f),tonumber(l),k} end
local th=64; local bit={U=1,D=2,L=4,R=8,B=16,C=32,A=64,S=128}
T[5]=s:install_write_tap(0xa10002,0xa10003,'th',function(a,d) th=d&64 end)
T[6]=s:install_read_tap(0xa10002,0xa10003,'pad',safe(function() local k=0; for _,x in ipairs(sc) do if n>=x[1] and n<x[1]+x[2] then for c in x[3]:gmatch('.') do k=k|bit[c] end end end
  if th~=0 then return 0xffff~(k&0x3f) end return 0xfff3~((k&3)|((k&64)>>2)|((k&128)>>2)) end))
local lr=0; SUB=emu.add_machine_frame_notifier(safe(function() n=n+1; if went and n>went+4 then if not LEGACY and TOPL<204 then SHORT=SHORT+1 end; LEGACY=false; TOPL=0 end; if went then print('F '..n..' reads '..(reads-lr)..' dma '..(DM or 0)..string.format(' pc %x',cpu.state['CURPC'].value)); io.stdout:flush(); lr=reads; DM=0 end
  if n>=FROM and n%EVERY==0 then for _,x in pairs(m.screens) do x:snapshot(string.format('s%05d.png',n)) break end end
  if went and n%60==0 then print("SCANS",n,m.time.seconds+m.time.attoseconds/1e18) end
  if n>=LAST then print('SCROLL closest to the beam, line, frame',LEAD[1],LEAD[2],LEAD[3],'frames cut short',SHORT); local o={}; for k,v in pairs(CL or {}) do o[#o+1]=k end table.sort(o); for i,k in ipairs(o) do o[i]=k..':'..CL[k] end; print('COLOURS sent at line:times '..table.concat(o,' ')); local q={}; for k,v in pairs(ONC or {}) do q[#q+1]=k..':'..v end table.sort(q); print('COLOURS switch-on line+cycles:times '..table.concat(q,' ')); print('DISPLAY ON lines',on[1],on[2],'OFF',off[1],off[2],'reads',reads); RQ:write(string.pack('<c1I8I4I2I2','Q',0,0,0,0)); RQ:flush(); m:exit() end end))
