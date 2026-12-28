-- TROLLfx BCF2000 V0.2 / MPC 3.11
local d=trollfxBcf2000
local bank,send4,tick=0,false,0
local active=false
local cache,held={},{}
local function midi(v) return math.floor(math.max(0,math.min(1,v))*127+0.5) end
local function out(cc,v)
 if cache[cc]~=v then cache[cc]=v; d.midiOut.SendMIDICC(15,cc,v,0) end
end
local function count() return mpc.tracks.normalTracks.Count.value end
local function prop(cc,t)
 if cc<28 then return t.Volume end
 if cc<40 then return t.Pan end
 if cc<48 then return t.Send1 end
 if cc<56 then return t.Send2 end
 if send4 then return t.Send4 end
 return t.Send3
end
local function sync()
 if not active then return end
 local n=count()
 local maxbank=math.max(0,math.floor((n-1)/8)*8)
 if bank>maxbank then bank=maxbank; cache={} end
 local selected=mpc.tracks.currentTrack.Index.value
 for i=0,7 do
  local idx=bank+i
  local t=nil
  if idx<n then t=mpc.tracks.normalTracks[idx] end
  for _,base in ipairs({20,32,40,48,56}) do
   local cc=base+i
   local v=0
   if t then v=midi(prop(cc,t).value) elseif base==32 then v=64 end
   out(cc,v)
  end
  out(64+i,t and t.Mute.value and 127 or 0)
  out(72+i,t and selected==idx and 127 or 0)
 end
 out(80,bank>0 and 127 or 0)
 out(81,bank+8<n and 127 or 0)
 out(82,(not send4 or tick%8<4) and 127 or 0)
end
local function feedback() mpc.ui.ShowTUIFeedback("BCF2000: tracks "..(bank+1).."-"..(bank+8).." / Send "..(send4 and "4" or "3")) end
local function mappings(add)
 for _,range in ipairs({{20,27},{32,83}}) do
  for cc=range[1],range[2] do
   if add then d.mappings.script.AddCCToScript(15,cc) else d.mappings.script.RemoveCCToScript(15,cc) end
  end
 end
end
function trollfxBcf2000.OnLoad()
 bank=0; send4=false; tick=0; cache={}; held={}; active=true
 mappings(true); sync(); d.timer.Start(30); feedback()
end
function trollfxBcf2000.OnUnload()
 active=false; d.timer.Stop(); mappings(false)
end
function trollfxBcf2000.HandleMIDICC(ch,cc,v)
 if not active or ch~=15 or v<0 or v>127 then return end
 if (cc>=20 and cc<=27) or (cc>=32 and cc<=63) then
  local i=cc<28 and cc-20 or (cc-32)%8
  if bank+i>=count() then return end
  local p=prop(cc,mpc.tracks.normalTracks[bank+i])
  if midi(p.value)~=v then p.value=v/127 end
  cache[cc]=v
 elseif cc>=64 and cc<=83 then
  if v==0 then held[cc]=false; return end
  if held[cc] then return end
  held[cc]=true
  if cc<72 then
   local idx=bank+cc-64
   if idx<count() then local p=mpc.tracks.normalTracks[idx].Mute; p.value=not p.value end
  elseif cc<80 then
   local idx=bank+cc-72
   if idx<count() then mpc.clipMatrix.SelectTrack(idx) end
  elseif cc==80 then bank=math.max(0,bank-8); cache={}; feedback()
  elseif cc==81 then if bank+8<count() then bank=bank+8; cache={}; feedback() end
  elseif cc==82 then send4=not send4; tick=0; for k=56,63 do cache[k]=nil end; cache[82]=nil; feedback()
  end
  cache[cc]=nil; sync()
 end
end
function trollfxBcf2000.HandleMIDINoteOn(channel,note,velocity) end
function trollfxBcf2000.HandleMIDINoteOff(channel,note,velocity) end
function trollfxBcf2000.HandleMIDISysex(sysexChars) end
function trollfxBcf2000.HandleTimer() tick=(tick+1)%8; sync() end

