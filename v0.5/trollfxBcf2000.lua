-- TROLLfx BCF2000 V0.5 / MPC 3.11 controller scripting interface 1.0
-- Existing preset 01; MIDI channel 16, USB MIDI port 1. No firmware modifications.
local deviceName = "trollfxBcf2000" -- script identity
local d = trollfxBcf2000
local CH, PORT, WIDTH = 15, 0, 8
local FADER, PAN, SEND_A, SEND_B, SEND_CD = 20, 32, 40, 48, 56
local MUTE, SELECT, T1, T2, T3, T4 = 64, 72, 80, 81, 82, 83
local INTERVAL, DOUBLE_MS, HOLD_MS, SETTLE_MS = 30, 280, 650, 350
local MODE_NAMES = {volume="Volume", a="Send A", b="Send B", c="Send C", d="Send D", q="Q-Link"}
local SEND_PROPS = {a="Send1", b="Send2", c="Send3", d="Send4"}
local encoderBases = {PAN, SEND_A, SEND_B, SEND_CD}
local active, clock, lastClock, bank, trackCount, selected, engineMode
local mode, rotaryD, dance, danceStart, cache, blocked, qNames
local pressed, pending, combo, comboStart, comboFired
local danceSpeed, dancePattern, dancePatternCC, dancePhase, danceLast, danceMotor
local traceLast, traceCache, qBank
local DANCES={"Wave","Chase","Flip-flop","Pairs","Staircase","Bounce"}

-- Monotonic elapsed time derived from the SDK's wrapping 32-bit clock.
local function now()
    local raw = d.timer.Now()
    if lastClock then clock = clock + (raw-lastClock)%4294967296 end
    lastClock = raw
    return clock
end
local function clamp(v, lo, hi) return math.max(lo,math.min(hi,v)) end
local function midi(v) return math.floor(clamp(v,0,1)*127+0.5) end
local function count() return mpc.tracks.normalTracks.Count.value end
local function track(i)
    local idx = bank+i
    if idx>=0 and idx<trackCount then return mpc.tracks.normalTracks[idx] end
    return nil
end
local function out(cc,v)
    if cache[cc]~=v then
        cache[cc]=v
        d.midiOut.SendMIDICC(CH,cc,v,PORT)
    end
end
local function invalidate(base, t, settle)
    for i=0,WIDTH-1 do
        cache[base+i]=nil
        if settle then blocked[base+i]=t+SETTLE_MS end
    end
end
local function resetTrackFeedback(t)
    if mode~="q" then invalidate(FADER,t,true) end
    for _,base in ipairs(encoderBases) do invalidate(base,t,true) end
    invalidate(MUTE,t,false)
    invalidate(SELECT,t,false)
end

-- The screen aperture is authoritative, NOT rounded to a multiple of eight.
-- It is documented for the clip matrix; physical mixer-view behavior needs a hardware check.
local function refreshContext(t)
    local n = count()
    local origin = clamp(mpc.clipMatrixAperture.OriginX.value,0,math.max(0,n-1))
    local sel = mpc.tracks.currentTrack.Index.value
    if bank~=origin or trackCount~=n then
        bank,trackCount=origin,n
        resetTrackFeedback(t)
    end
    if mode=="q" then
        local currentMode = mpc.engineMode.CurrentMode.value
        if selected~=sel or engineMode~=currentMode then
            qNames={}
            invalidate(FADER,t,true)
        end
        engineMode=currentMode
    end
    selected=sel
end
local function qlink(i)
    local idx=qBank*WIDTH+i
    if idx>=mpc.force.qlinks.GetNumQLinks() then return nil end
    return mpc.force.qlinks[idx]
end
local function qTarget(i,t)
    local q=qlink(i)
    local name=q and q.TargetName.value or ""
    if qNames[i]~=name then
        qNames[i]=name
        cache[FADER+i]=nil
        blocked[FADER+i]=t+SETTLE_MS
    end
    if name=="" then return nil end
    return q
end
-- Diagnostic: actual Force versus generic control-surface slot mapping, including
-- normalized position, raw target value and displayed value. No host writes.
local function traceQLinks(t)
    if t-traceLast<250 then return end
    traceLast=t
    local function snapshot(label, get)
        local ok,line=pcall(function()
            local bank=get()
            local n=bank.GetNumQLinks()
            local parts={}
            for i=0,math.min(n,16)-1 do
                local q=bank[i]
                parts[#parts+1]=string.format("%d:%s=%s/%s/%s",i+1,
                    tostring(q.TargetName.value),tostring(q.GetPosition()),
                    tostring(q.GetValue()),tostring(q.ValueString.value))
            end
            return label.." count="..n.." "..table.concat(parts," | ")
        end)
        if not ok then line=label.." unavailable" end
        if traceCache[label]~=line then
            traceCache[label]=line
            print("TROLLfx-QLINK-05 "..line)
        end
    end
    snapshot("Force",function() return mpc.force.qlinks end)
    snapshot("ControlSurface",function() return mpc.controlSurface.qlinks end)
end
local function faderProp(tr)
    if not tr or mode=="q" then return nil end
    if mode=="volume" then return tr.Volume end
    return tr[SEND_PROPS[mode]]
end
local function encoderProp(base,tr)
    if not tr then return nil end
    if base==PAN then return tr.Pan end
    if base==SEND_A then return tr.Send1 end
    if base==SEND_B then return tr.Send2 end
    return rotaryD and tr.Send4 or tr.Send3
end
local function feedback()
    local hi=math.min(bank+WIDTH,trackCount)
    local range=trackCount==0 and "No tracks" or ("Tracks "..(bank+1).."-"..hi)
    mpc.ui.ShowTUIFeedback("BCF V0.5: "..MODE_NAMES[mode]..(mode=="q" and (" bank "..(qBank+1)) or "").." faders | Rot D: Send "..(rotaryD and "D" or "C").." | "..range)
end
local function normalSync(t)
    refreshContext(t)
    if mode=="q" then traceQLinks(t) end
    local flash=math.floor(t/125)%2==0 -- 4 Hz full cycles
    for i=0,WIDTH-1 do
        local tr=track(i)
        local v=0
        if mode=="q" then
            local q=qTarget(i,t)
            if q then v=clamp(math.floor(q.GetPosition()+0.5),0,127) end
        else
            local p=faderProp(tr)
            if p then v=midi(p.value) end
        end
        out(FADER+i,v)
        for _,base in ipairs(encoderBases) do
            local p=encoderProp(base,tr)
            out(base+i,p and midi(p.value) or (base==PAN and 64 or 0))
        end
        out(MUTE+i,tr and tr.Mute.value and 127 or 0)
        out(SELECT+i,tr and selected==bank+i and 127 or 0)
    end
    out(T1,(mode=="a" or (mode=="b" and flash)) and 127 or 0)
    out(T2,(mode=="c" or (mode=="d" and flash)) and 127 or 0)
    out(T3,mode=="volume" and 127 or 0)
    out(T4,mode=="q" and (qBank==0 or flash) and 127 or 0)
end
local function danceSync(t)
    -- Phase accumulation prevents jumps when changing speed. Limit motor commands
    -- to 4 MIDI steps per 30 ms tick even for abrupt patterns.
    local dt=clamp(t-danceLast,0,100)
    danceLast=t
    local rate=0.25+1.5*danceSpeed/127
    dancePhase=(dancePhase+dt*rate/4800)%1
    local beat=math.floor(dancePhase*8)%8
    local chase=math.floor(dancePhase*16)%8
    for i=0,WIDTH-1 do
        local x=dancePhase*2*math.pi
        local shape,lit
        if dancePattern==1 then
            shape=math.sin(x-i*math.pi/4);lit=chase==i
        elseif dancePattern==2 then
            shape=math.max(-1,1-2*math.min((i-beat)%8,(beat-i)%8));lit=beat==i
        elseif dancePattern==3 then
            lit=(i+math.floor(dancePhase*4))%2==0;shape=lit and 1 or -1
        elseif dancePattern==4 then
            lit=(i//2)==(beat//2);shape=lit and 1 or -1
        elseif dancePattern==5 then
            shape=2*((i+beat)%8)/7-1;lit=(i+beat)%8>=4
        else
            local step=math.floor(dancePhase*14)
            local head=step<=7 and step or 14-step
            lit=i==head;shape=lit and 1 or -0.65
        end
        local target=math.floor(64+42*shape+0.5)
        local prev=danceMotor[i] or 64
        local v=prev+clamp(target-prev,-4,4)
        danceMotor[i]=v
        out(FADER+i,v)
        for _,base in ipairs(encoderBases) do
            local ring=math.floor(63.5+63.5*shape+0.5)
            out(base+i,ring)
        end
        out(MUTE+i,lit and 127 or 0)
        out(SELECT+i,(not lit) and 127 or 0)
    end
    for i=0,3 do out(T1+i,beat%4==i and 127 or 0) end
end
local function danceControl(cc,v)
    if cc<PAN or cc>=MUTE then return end
    local i=(cc-PAN)%WIDTH
    if i>1 then return end
    -- In absolute B-Control mode the animated ring feedback changes the
    -- encoder's current value. Interpret knob motion relative to the last
    -- displayed value, not as an absolute speed or pattern selection.
    local delta=clamp(v-(cache[cc] or v),-16,16)
    if delta==0 then return end
    cache[cc]=v
    if i==0 then
        danceSpeed=clamp(danceSpeed+delta*2,0,127)
    else
        dancePatternCC=clamp(dancePatternCC+delta*2,0,127)
        local p=math.min(#DANCES,math.floor(dancePatternCC*#DANCES/128)+1)
        if p~=dancePattern then
            dancePattern=p
            mpc.ui.ShowTUIFeedback("BCF Dance: "..DANCES[p])
        end
    end
end
local function sync(t)
    if not active then return end
    if dance then danceSync(t) else normalSync(t) end
end
local function setMode(newMode,t)
    if dance then return end
    if newMode~=mode then
        mode=newMode
        qNames={}
        invalidate(FADER,t,true)
    end
    normalSync(t)
    feedback()
end
local function toggleRotaryD(t)
    if dance then return end
    rotaryD=not rotaryD
    invalidate(SEND_CD,t,true)
    normalSync(t)
    feedback()
end
local function moveBank(delta,t)
    if dance then return end
    refreshContext(t)
    local requested=clamp(bank+delta,0,math.max(0,trackCount-1))
    mpc.clipMatrixAperture.MoveToColumn(requested)
    -- Read actual clamped UI origin; never maintain a separate phantom bank.
    normalSync(t)
    feedback()
end
local function toggleDance(t)
    dance=not dance
    pending={}
    if dance then
        danceMotor={}
        for i=0,WIDTH-1 do danceMotor[i]=cache[FADER+i] or 64 end
        dancePhase,danceLast=0,t
    end
    cache={}
    if dance then
        danceStart=t
        mpc.ui.ShowTUIFeedback("BCF Dance: "..DANCES[dancePattern].." | Knob 1 speed / 2 pattern")
    else
        -- Ignore any CCs from returning motors while they settle at real values.
        refreshContext(t)
        invalidate(FADER,t,true)
        for _,base in ipairs(encoderBases) do invalidate(base,t,true) end
        feedback()
    end
    sync(t)
end

-- Aux buttons: release-time taps, delayed singles, two-button chords consume both taps.
-- T3 double tap toggles rotary group D's C/D assignment without changing fader mode.
local function single(cc,t)
    if cc==T1 then setMode("a",t)
    elseif cc==T2 then setMode("c",t)
    elseif cc==T3 then setMode("volume",t)
    elseif cc==T4 then
        if mode=="q" and mpc.force.qlinks.GetNumQLinks()>WIDTH then
            qBank=1-qBank
            qNames={}
            invalidate(FADER,t,true)
            normalSync(t)
            feedback()
        else
            setMode("q",t)
        end
    end
end
local function double(cc,t)
    if cc==T1 then setMode("b",t)
    elseif cc==T2 then setMode("d",t)
    elseif cc==T3 then toggleRotaryD(t)
    else single(cc,t) end
end
local function flushTaps(t,except)
    for cc=T1,T4 do
        local when=pending[cc]
        if when and cc~=except and not pressed[cc] and t-when>=DOUBLE_MS then
            pending[cc]=nil
            single(cc,t)
        end
    end
end
local function detectCombo(t)
    if combo then return end
    local kind
    if pressed[T3] and pressed[T4] then kind="dance"
    elseif not dance and pressed[T1] and pressed[T3] then kind="left"
    elseif not dance and pressed[T2] and pressed[T4] then kind="right"
    end
    if not kind then return end
    combo,comboStart,comboFired=kind,t,false
    pending={}
    if kind~="dance" then
        comboFired=true
        moveBank(kind=="left" and -WIDTH or WIDTH,t)
    end
end
local function allAuxReleased()
    for cc=T1,T4 do if pressed[cc] then return false end end
    return true
end
local function aux(cc,v,t)
    if v>0 then
        if pressed[cc] then return end
        flushTaps(t,cc)
        -- If the first tap has expired, commit it before a new press.
        if pending[cc] and t-pending[cc]>=DOUBLE_MS then
            pending[cc]=nil; single(cc,t)
        end
        pressed[cc]=true
        detectCombo(t)
    else
        if not pressed[cc] then return end
        pressed[cc]=nil
        if combo then
            if combo=="dance" and not comboFired then comboFired=true end
            if allAuxReleased() then combo=nil; comboFired=false end
            return
        end
        if dance then return end
        if cc==T4 then single(cc,t); return end
        if pending[cc] then
            pending[cc]=nil; double(cc,t)
        else
            pending[cc]=t
        end
    end
end
local function handleGestureTimer(t)
    if combo=="dance" and not comboFired and pressed[T3] and pressed[T4] and t-comboStart>=HOLD_MS then
        comboFired=true
        toggleDance(t)
    end
    if not combo and not dance then flushTaps(t) end
end
local function mappings(add)
    for _,range in ipairs({{FADER,FADER+7},{PAN,T4}}) do
        for cc=range[1],range[2] do
            if add then d.mappings.script.AddCCToScript(CH,cc)
            else d.mappings.script.RemoveCCToScript(CH,cc) end
        end
    end
end

function trollfxBcf2000.OnLoad()
    active=true
    clock,lastClock=0,nil
    bank,trackCount,selected,engineMode=-1,-1,-1,nil
    mode,rotaryD,dance,danceStart="volume",false,false,0
    danceSpeed,dancePattern,dancePatternCC,dancePhase,danceLast,danceMotor=64,1,10,0,0,{}
    traceLast,traceCache,qBank=-250,{},0
    cache,blocked,qNames,pressed,pending={},{},{},{},{}
    combo,comboStart,comboFired=nil,0,false
    mappings(true)
    normalSync(now())
    d.timer.Start(INTERVAL)
    mpc.ui.ShowTUIFeedback("TROLLfx BCF2000 V0.5 loaded")
    feedback()
end
function trollfxBcf2000.OnUnload()
    active=false
    d.timer.Stop()
    mappings(false)
    -- Don't command the motors on shutdown; just clear button lights.
    for cc=MUTE,T4 do out(cc,0) end
end
function trollfxBcf2000.HandleMIDICC(ch,cc,v)
    if not active or ch~=CH or v<0 or v>127 then return end
    local t=now()
    if cc>=T1 and cc<=T4 then aux(cc,v,t); return end
    if dance then
        danceControl(cc,v)
        if cc>=MUTE and cc<T1 and v==0 then pressed[cc]=nil end
        return
    end
    refreshContext(t)
    if (cc>=FADER and cc<FADER+WIDTH) or (cc>=PAN and cc<MUTE) then
        local isFader=cc<FADER+WIDTH
        local i=isFader and cc-FADER or (cc-PAN)%WIDTH
        local tr=track(i)
        local q=nil
        if isFader and mode=="q" then q=qTarget(i,t) end
        -- Prevent stale/returning motor data from changing newly mapped parameters.
        if blocked[cc] and t<blocked[cc] then return end
        if q then
            if math.floor(q.GetPosition()+0.5)~=v then
                q.SetPosition(v)
            end
        else
            local p=isFader and faderProp(tr) or nil
            if not isFader then p=encoderProp(cc-i,tr) end
            if not p then return end
            if midi(p.value)~=v then
                p.value=(not isFader and cc-i==PAN and v==64) and 0.5 or v/127
            end
        end
        cache[cc]=v
    elseif cc>=MUTE and cc<T1 then
        if v==0 then pressed[cc]=nil; return end
        if pressed[cc] then return end
        pressed[cc]=true
        local i=(cc-MUTE)%WIDTH
        local tr=track(i)
        if tr then
            if cc<SELECT then tr.Mute.value=not tr.Mute.value
            else mpc.clipMatrix.SelectTrack(bank+i) end
        end
        cache[cc]=nil
        normalSync(t)
    end
end
function trollfxBcf2000.HandleMIDINoteOn(channel,note,velocity) end
function trollfxBcf2000.HandleMIDINoteOff(channel,note,velocity) end
function trollfxBcf2000.HandleMIDISysex(sysexChars) end
function trollfxBcf2000.HandleTimer()
    if not active then return end
    local t=now()
    handleGestureTimer(t)
    sync(t)
end
