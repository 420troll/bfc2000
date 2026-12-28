local function prop(initial)
    local v,w=initial,0
    return setmetatable({writes=function() return w end},{
        __index=function(_,k) if k=="value" then return v end end,
        __newindex=function(_,k,x) assert(k=="value");v=x;w=w+1 end})
end
local pool={Count=prop(20)}
for i=0,19 do
    pool[i]={Volume=prop(i/20),Pan=prop(.5),Send1=prop(.1),Send2=prop(.2),
             Send3=prop(.3),Send4=prop(.4),Mute=prop(false)}
end
local sel,origin,screenMode=prop(0),prop(0),prop("Matrix")
local q,qp,qw={}, {}, {}
for i=0,15 do
    qp[i],qw[i]=10+i,0
    local j=i
    q[i]={TargetName=prop("Cutoff "..i),ValueString=prop("test"),GetValue=function() return qp[j]/127 end,GetPosition=function() return qp[j] end,
          SetPosition=function(v) qp[j]=v;qw[j]=qw[j]+1 end}
end
q.GetNumQLinks=function() return 16 end
local time, timer, out, mapped, messages, sends=0,false,{}, {}, {},0
mpc={
    tracks={normalTracks=pool,currentTrack={Index=sel}},
    clipMatrix={SelectTrack=function(i) sel.value=i end},
    clipMatrixAperture={OriginX=origin,MoveToColumn=function(i)
        origin.value=math.max(0,math.min(i,pool.Count.value-8))
    end},
    engineMode={CurrentMode=screenMode},
    force={qlinks=q},controlSurface={qlinks=q},
    ui={ShowTUIFeedback=function(msg) messages[#messages+1]=msg end}
}
trollfxBcf2000={
    mappings={script={AddCCToScript=function(ch,cc) assert(ch==15);mapped[cc]=true end,
        RemoveCCToScript=function(ch,cc) assert(ch==15);mapped[cc]=nil end}},
    midiOut={SendMIDICC=function(ch,cc,v,port)
        assert(ch==15 and port==0 and math.type(v)=="integer" and v>=0 and v<=127)
        out[cc]=v;sends=sends+1
    end},
    timer={Start=function(ms) assert(ms==30);timer=true end,Stop=function() timer=false end,
        Now=function() return time%4294967296 end}
}
dofile("v0.6/trollfxBcf2000.lua")
local d=trollfxBcf2000
local function tick(ms)
    for i=1,math.ceil(ms/30) do time=time+30; d.HandleTimer() end
end
local function cc(n,v) d.HandleMIDICC(15,n,v) end
local function tap(n) cc(n,127);tick(30);cc(n,0) end
local function single(n) tap(n);tick(310);tick(360) end
local function double(n) tap(n);tick(60);tap(n);tick(360) end
local function chord(a,b,hold) cc(a,127);tick(30);cc(b,127);tick(hold or 60);cc(b,0);cc(a,0);tick(360) end
local function eq(actual,expected,label)
    assert(actual==expected,(label or "expected")..": "..tostring(actual).." ~= "..tostring(expected))
end
local function totalWrites()
    local n=0
    for i=0,19 do for _,p in pairs(pool[i]) do n=n+p.writes() end end
    for i=0,15 do n=n+qw[i] end
    return n
end
local function noWrite(fn) local w=totalWrites();fn();eq(totalWrites(),w,"unexpected host write") end
local function midi(v) return math.floor(v*127+.5) end
local function numMapped() local n=0;for _ in pairs(mapped) do n=n+1 end;return n end

d.OnLoad()
eq(numMapped(),60);assert(timer);eq(out[82],127);eq(out[20],0);eq(out[27],midi(7/20))
eq(totalWrites(),0);local before=sends;tick(360);eq(sends,before,"dedup")
-- Feedback and motor echo preserve the precise original value.
pool[0].Volume.value=.54321;tick(30);eq(out[20],69);noWrite(function() cc(20,69) end)
cc(20,99);eq(pool[0].Volume.value,99/127)
-- Exact one-column screen moves, including a CC arriving before the next timer.
origin.value=1;noWrite(function() cc(20,127) end);tick(360);eq(out[20],midi(1/20));cc(20,100);eq(pool[1].Volume.value,100/127)
origin.value=2;tick(360);eq(out[20],midi(2/20));eq(out[27],midi(9/20))
-- Bank chords: move screen, no single actions, clamp to last visible window.
chord(81,83);eq(origin.value,10);eq(out[82],127);chord(81,83);eq(origin.value,12)
chord(80,82);eq(origin.value,4);eq(out[82],127)
-- Independent fader A/B/C/D, encoders, LEDs, and transition suppression.
single(80);eq(out[80],127);eq(out[20],13);cc(20,90);eq(pool[4].Send1.value,90/127)
eq(pool[4].Volume.value,4/20);cc(32,64);eq(pool[4].Pan.value,.5)
cc(40,50);eq(pool[4].Send1.value,50/127);tick(30);eq(out[20],50)
double(80);eq(out[20],25);local old=out[80];tick(125);assert(out[80]~=old);cc(20,91);eq(pool[4].Send2.value,91/127)
single(81);eq(out[81],127);eq(out[20],38)
double(81);eq(out[20],51);cc(20,92);eq(pool[4].Send4.value,92/127)
-- Group D toggles independently. Faders must not jump back to volume.
double(82);eq(pool[4].Send4.value,92/127);eq(out[56],92);cc(56,88);eq(pool[4].Send4.value,88/127)
double(82);eq(out[56],38);cc(56,70);eq(pool[4].Send3.value,70/127)
-- Q-Link faders follow the physical Force OLED order, not linear virtual slots.
local bank1={12,8,4,0,13,9,5,1}
local bank2={14,10,6,2,15,11,7,3}
single(83);eq(out[83],127)
for i=0,7 do eq(out[20+i],qp[bank1[i+1]]) end
for i=0,7 do cc(20+i,100+i);eq(qp[bank1[i+1]],100+i) end
single(83)
for i=0,7 do eq(out[20+i],qp[bank2[i+1]]) end
for i=0,7 do cc(20+i,80+i);eq(qp[bank2[i+1]],80+i) end
for i=0,7 do eq(qp[bank1[i+1]],100+i) end
single(83);eq(out[20],100)
cc(48,77);eq(pool[4].Send2.value,77/127)
qp[12]=49;tick(30);eq(out[20],49)
q[12].TargetName.value="Resonance";qp[12]=31
noWrite(function() cc(20,127) end);tick(360);eq(out[20],31);cc(20,64);eq(qp[12],64)
q[12].TargetName.value="";tick(360);eq(out[20],0);noWrite(function() cc(20,127) end)
q[12].TargetName.value="Filter";tick(360)
sel.value=5;noWrite(function() cc(20,127) end);tick(360)
-- Mute/select remain track functions while faders follow Q-Links.
tap(64);eq(pool[4].Mute.value,true);eq(out[64],127)
tap(72);eq(sel.value,4);eq(out[72],127);tick(360)
-- Dance needs uninterrupted long chord; no accidental actions on release.
local fixed=out[20];chord(82,83,90);eq(out[20],fixed);eq(out[83],127)
cc(82,127);cc(83,127);tick(90);cc(82,0);tick(90);cc(82,127);tick(720);cc(83,0);cc(82,0);tick(360);eq(out[20],fixed)
-- Dance: all mapped input and returning motor CCs cannot alter host parameters.
noWrite(function()
    chord(82,83,720);local f=out[20];tick(450);assert(out[20]~=f)
    -- Rotating the first two encoders uses relative motion from feedback, while all rings dance.
    -- Simulate a series of visible absolute CC changes to vary speed and choose patterns.
    for k=1,20 do
        local v=out[32]
        if v<127 then cc(32,math.min(v+12,127)) end
        local pat=out[33]
        if pat<127 then cc(33,math.min(pat+12,127)) end
        local old=out[20];tick(30);assert(math.abs(out[20]-old)<=4)
        eq(out[32],out[40]);eq(out[33],out[41])
    end
    -- Exact feedback echoes cannot alter speed or pattern.
    cc(32,out[32]);cc(33,out[33]);tick(30)
    for i=20,79 do cc(i,127);cc(i,0) end
    single(80);tick(300)
    chord(82,83,720);eq(out[83],127);eq(out[20],qp[12])
end)
-- Transition guard and no unintentional write from returning motors.
cc(82,127);cc(83,127);tick(720);cc(83,0);cc(82,0)
cc(82,127);cc(83,127);tick(660);cc(83,0);cc(82,0)
noWrite(function() cc(20,127);cc(40,127) end);tick(360)
single(82);eq(out[82],127);eq(out[20],midi(pool[4].Volume.value))
-- Empty tracks park faders; invalid slots never write; wrong MIDI channel ignored.
pool.Count.value=3;origin.value=0;tick(360);eq(out[27],0)
noWrite(function() cc(27,127);cc(71,127);cc(79,127);d.HandleMIDICC(0,20,127) end)
pool.Count.value=0;tick(360);eq(out[20],0);noWrite(function() cc(20,127) end)
pool.Count.value=20;origin.value=3;tick(360);eq(out[20],midi(pool[3].Volume.value))
d.OnUnload();eq(numMapped(),0);assert(not timer);noWrite(function() cc(20,127);tick(60) end)
-- Reconnect resets state and handles clock overflow.
time=4294967200;d.OnLoad();tick(400);eq(out[82],127);cc(20,75);eq(pool[3].Volume.value,75/127)
d.OnUnload()
print("PASS: bank/one-column scroll, 6 modes, A/B/C/D gestures, independent rotary D, Q-Link and target changes, mute/select, dance isolation/restore, bounds, reconnect, clock wrap")
