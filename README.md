# TROLLfx BCF2000 — Akai Force motorized mixer

Native controller script for **Akai Force firmware 3.11** using the **official MPC controller scripting SDK 1.0**. No firmware patching or runtime memory scanning.

## Status

- **V0.1 hardware verified:** eight USB-connected motorized faders follow Force track volumes; moving physical faders updates mixer volumes. Tested on Force with Behringer BCF2000 preset 01. Original source archived under `v0.1/`.
- **V0.2 design/development:** banking, pan, sends, mute, select and encoder LED feedback. No V0.2 hardware claim yet.
- **Research:** context-sensitive Q-Link following, macros and optional transient Force text feedback.

## Working V0.1 installation

Copy `v0.1/trollfxBcf2000.lua` and `v0.1/trollfxBcf2000.ini` to the Force internal storage at `/sdcard/Force Documents/Devices/TROLLfx BCF2000/`. Enable controller scripts in **Preferences > Enhancements**, rescan if needed. **Do not install V0.2 development files over the running V0.1 until tested.**

The BCF2000 currently uses **preset 01**, **MIDI channel 16**, and fader **CC20–27**. The controller's **USB MIDI 1** is the bidirectional control port; **MIDI 2 and 3 remain free for the hardware DIN connections**. Do not change BCF USB modes as part of this project.

The port aliases in the INI are matching alternatives; the Force enumerated the BCF as `BCF2000 MIDI 1`. V0.1 Lua is exactly the last working script; INI only updates that port match.

## Product direction

The Force's built-in controls already handle transport, clip launch and solo. This project should **complement** the Force rather than duplicate them:

| Surface | Function |
|---|---|
| BCF motor faders | Track volumes, independent of encoder mode |
| Eight endless encoders + LED rings | Pan / Send 1–4 / optional Q-Link follow / macros |
| Buttons row A | Mute with two-way LED feedback |
| Buttons row B | Select track, not record arm |
| Bank controls | Previous / next eight tracks, motors follow the new bank |
| Force Q-Link knobs | Preserve existing native synth/plugin controls |
| Force display | Optional mode feedback only if the SDK supports non-disruptive messages |

See [docs/ROADMAP.md](docs/ROADMAP.md) for hardware mapping and development stages.

## Sources

- [Official MPC controller scripting documentation](https://github.com/inmusic-software/mpc-sdk/tree/main/features/code/midi-controller-scripts)
- [Official API reference](https://github.com/inmusic-software/mpc-sdk/blob/main/features/code/midi-controller-scripts/docs/api-reference.md)
- [BCF2000 manual](https://cdn-media.empowertribe.com/f7ed6841b8a24e4593da9e014e30e13c/BCF2000_BCR2000_M_EN.pdf)
- [Original V0.1 repository branch](https://github.com/420troll/TROLLfx-Spatial-Studio/tree/chatgpt/motor-fader-bridge-v01/controller-scripts/BCF2000)
