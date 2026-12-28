# TROLLfx BCF2000 — Akai Force motorized mixer

Native controller script for Akai Force firmware 3.11 using the official MPC controller scripting SDK 1.0. No firmware patching or runtime memory scanning.

**Latest: V0.3** — installed on the Force, static validator and Lua mock tests passed. Hardware reload and acceptance tests pending. See [V0.3 controls and test guide](v0.3/README.md).

- [V0.3 script](v0.3/trollfxBcf2000.lua) and [INI](v0.3/trollfxBcf2000.ini)
- [V0.2 script](v0.2/trollfxBcf2000.lua) — known-good hardware baseline
- [V0.1](v0.1/) — bidirectional motor volume verified

## Features
- Eight motor faders: volume, individual sends A–D or context-following native Force Q-Links.
- Eight encoders: independent pan and send A/B/C/D with appropriate preset ring styles.
- Exact clip-matrix horizontal follow, even one column at a time; bank left/right gestures.
- Track mute and selection, two-way feedback, fast flashing alternate send mode.
- Output-only dancing fader and ring animation, with protected mixer and restored live state.
- Transient Force on-screen fader/encoder mode feedback. No unsupported OLED manipulation.

## Installation

Copy the matching Lua and INI files to the Force user Devices folder:
`/sdcard/Force Documents/Devices/TROLLfx BCF2000/`. Enable **Unverified Controller Scripts** under Preferences > Enhancements, then toggle it off/back on to reload after a file change. Keep the BCF2000 on preset 01, USB MIDI 1, channel 16. The INI lists matching port aliases; MIDI 2/3 remain available for DIN routing.

See [V0.3 guide](v0.3/README.md), [original roadmap](docs/ROADMAP.md), and the [official controller scripting documentation](https://github.com/inmusic-software/mpc-sdk/tree/main/features/code/midi-controller-scripts). 
The [official API reference](https://github.com/inmusic-software/mpc-sdk/blob/main/features/code/midi-controller-scripts/docs/api-reference.md) describes the MPC 3.11 interface.
[BCF2000 manual](https://cdn-media.empowertribe.com/f7ed6841b8a24e4593da9e014e30e13c/BCF2000_BCR2000_M_EN.pdf).
[Original V0.1 repository branch](https://github.com/420troll/TROLLfx-Spatial-Studio/tree/chatgpt/motor-fader-bridge-v01/controller-scripts/BCF2000).
