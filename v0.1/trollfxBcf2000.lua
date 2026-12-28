-- TROLLfx BCF2000 Motor Control V0.1
-- Official MPC 3.11 controller-script API 1.0; no firmware changes.
-- Dedicated BCF preset 01: MIDI channel 16, fader CC 20-27, motor on.
-- First eight normal tracks only. No project writes at connect/disconnect.
local deviceName = "trollfxBcf2000"
local controlChannel = 15
local midiPortIndex = 0
local faderCCs = {20,21,22,23,24,25,26,27}
local refreshMs = 30
local lastPhysical = {}
local faderForCC = {}
local active = false
local needsBind = false
local trackCount = -1

local function toMidi(value)
    return math.floor(math.max(0, math.min(1, value)) * 127 + 0.5)
end

local function refreshBindings()
    trackCount = mpc.tracks.normalTracks.Count.value
    needsBind = false
    lastPhysical = {}
end

local function syncFaders()
    if not active then return end
    local count = mpc.tracks.normalTracks.Count.value
    if needsBind or count ~= trackCount then
        refreshBindings()
        count = trackCount
    end
    for i, cc in ipairs(faderCCs) do
        local target = 0
        if i - 1 < count then
            target = toMidi(mpc.tracks.normalTracks[i - 1].Volume.value)
        end
        if lastPhysical[i] ~= target then
            -- Store before sending, so an immediate identical echo is harmless.
            lastPhysical[i] = target
            trollfxBcf2000.midiOut.SendMIDICC(controlChannel, cc, target, midiPortIndex)
        end
    end
end

function trollfxBcf2000.OnLoad()
    active = true
    needsBind = false
    trackCount = -1
    lastPhysical = {}
    faderForCC = {}
    for i, cc in ipairs(faderCCs) do
        faderForCC[cc] = i
        trollfxBcf2000.mappings.script.AddCCToScript(controlChannel, cc)
    end
    mpc.tracks.normalTracks.Count:listen(function(value) needsBind = true end, deviceName)
    refreshBindings()
    syncFaders()
    trollfxBcf2000.timer.Start(refreshMs)
    mpc.ui.ShowTUIFeedback("TROLLfx BCF2000 V0.1: tracks 1-8")
end

function trollfxBcf2000.OnUnload()
    active = false
    trollfxBcf2000.timer.Stop()
    mpc.tracks.normalTracks.Count:stopListening(deviceName)
    for _, cc in ipairs(faderCCs) do
        trollfxBcf2000.mappings.script.RemoveCCToScript(controlChannel, cc)
    end
    faderForCC = {}
    lastPhysical = {}
    trackCount = -1
end

function trollfxBcf2000.HandleMIDICC(channel, cc, value)
    if not active or channel ~= controlChannel then return end
    local i = faderForCC[cc]
    if not i or value < 0 or value > 127 then return end
    if i - 1 >= mpc.tracks.normalTracks.Count.value then return end
    local prop = mpc.tracks.normalTracks[i - 1].Volume
    -- Don't convert the Force's more precise value into a 7-bit value
    -- when the BCF merely echoes its current motor target.
    if toMidi(prop.value) == value then
        lastPhysical[i] = value
        return
    end
    -- An incoming physical move is already at this position. No redundant reply.
    lastPhysical[i] = value
    prop.value = value / 127
end

function trollfxBcf2000.HandleMIDINoteOn(channel, note, velocity) end
function trollfxBcf2000.HandleMIDINoteOff(channel, note, velocity) end
function trollfxBcf2000.HandleMIDISysex(sysexChars) end
function trollfxBcf2000.HandleTimer()
    syncFaders()
end
