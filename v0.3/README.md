# TROLLfx BCF2000 V0.3 — performance controller

Target: first-generation Akai Force, MPC/Force 3.11, official controller scripting API 1.0. Release date: 2026-12-27.

## Install / reload

Use existing BCF preset 01 (standard B-Control, channel 16, USB MIDI 1). Leave the DIN ports free. The script pair belongs in the user Devices directory, on the tested Force:
`/sdcard/Force Documents/Devices/TROLLfx BCF2000/`

Replace the existing Lua file; the working INI can remain. The INI's scriptVersion stays 1.0 (SDK version, not project version). On Force, toggle **Unverified Controller Scripts** off and on in Preferences > Enhancements to reload. No plugin instance, project modification, firmware patch or restart required. The V0.3 status text should appear.

## Controls

Track mapping follows the first visible column of the Force clip matrix aperture, zero-based, including individual-track scrolling. The bank chords move the same aperture by eight tracks (subject to the host's own clamping). Verify actual Mixer screen horizontal scrolling on hardware; the SDK guarantees the clip matrix aperture, not an independent mixer scroll state. Missing tracks have parked faders, centered pan rings and off buttons.

| Lower-right assignable button | Single | Double / chord | LED |
|---|---|---|---|
| Top left (CC80) | Faders = send A | Double: send B | Solid A, fast flash B |
| Top right (CC81) | Faders = send C | Double: send D | Solid C, fast flash D |
| Bottom left (CC82) | Faders = volume | Double: toggle encoder group D between send C and D, leaving fader mode unchanged | Solid in volume mode |
| Bottom right (CC83) | Faders = eight native Force Q-Links | — | Solid in Q-Link mode |

Hold the two left buttons together for previous eight tracks; the two right buttons for next eight. Hold both bottom buttons continuously for about 0.65 seconds to enter/exit Dance. Short bottom chord does nothing. Single taps on the first three buttons are deferred for 280 ms to distinguish doubles. All track/encoder controls are blocked in Dance; its limited-travel wave drives motors, rings and LEDs only, then restores live values and waits 350 ms for motors/rings to settle. Use Dance for fun with hands clear of moving faders, not during critical performance.

Rotaries retain independent groups: A pan (center-out), B send A, C send B, D send C/D (bar).
Upper strip buttons: mute; lower strip buttons: select, not record arm.
On mode changes, Force shows transient status containing fader mode, current encoder D assignment, and track range. Q-Link target positions live-follow the Force's own context; no changes to the Force Q-Link mapping or OLED labels. Blank/unavailable Q-Link targets are parked and ignored. Mode/bank/target transitions suppress continuous input for 350 ms to protect newly mapped parameters.

## Feedback / testing

- V0.2 was reported working by the user; the original installed Lua was retrieved byte-for-byte.
- V0.3 official static checker: 0 errors, 0 warnings; luac executable unavailable, but the full script compiled and ran in the actual Lua 5.4 interpreter via the local shared-library harness.
- Mock tests cover one-track movement and clamped bank chords, all six fader modes, double taps, independent rotary D, Q-Link target/context changes, mute/select, motor echo precision, missing tracks, dance cancellation, no host writes during dance, return-to-live guard, reconnect and clock wrap.
- Physical deployment: SHA-256 of staged and installed Lua matched the tested build. V0.2 rollback remains at `trollfxBcf2000.lua.v02.bak` beside the installed script, without another INI. Actual V0.3 controller reload, gestures, feedback, target binding and mixer scroll must be tested on Force.
- Lua SHA-256: `c0b2c2580e28f72b59954297768a57e9dad8f71c3d561413a5accac5b8f6b934`
- V0.2 rollback SHA-256: `50c571cbb9cd55d7f53c025a635a429e27460a961ae28e95b9ed2d79c7851c53`

From repository root run `lua5.4 tests/test_controller.lua` or `python3 tests/run_lua54.py` (system Lua 5.4 shared library). Run SDK's `check_controller_script.py --strict v0.3/trollfxBcf2000.ini`.

### Hardware acceptance checklist

1. Reload and confirm volume motor feedback in both directions.
2. Scroll matrix one track. Confirm all eight strips follow, then test Mixer scroll separately.
3. Test A/B and C/D fader selection + LED flashing. Change sends on Force and BCF independently.
4. Verify encoder pan center and independent D group send C/D toggle. Verify mute/selection rows.
5. Activate Q-Link faders. Change plugin/track/context on the Force, verify motor positions and native knobs still work. Do not assume every context supplies eight named targets.
6. Hold bottom pair, verify wave, then hold again. Confirm mixer and plugin values did not change and motors restore.
7. Test left/right chords at track count boundaries; USB reconnect should reset to volume with encoder D on send C.
