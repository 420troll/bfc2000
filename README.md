# TROLLfx BCF2000 — Akai Force motorized mixer

**V1.0 — first stable release** · December 28, 2026. Native controller script for the Akai Force running official MPC/Force 3.11 (controller scripting API 1.0). No firmware modification or memory scanning.

## Quick start

1. Follow the [V1.0 setup guide](v1.0/README.md).
2. Program the BCF2000 with the [Python preset installer](v1.0/preset/install_preset.py) and its [BCL preset mapping](v1.0/preset/TROLLfx-Force-V02.txt). On the PC, connect the BCF via USB and run `python -m pip install mido python-rtmidi`, then `python install_preset.py` from the preset directory. It asks which preset slot to overwrite, backs up that slot, checks acknowledgements/readback, and verifies the saved preset. Alternatively use [BC Manager](https://mountainutilities.eu/bcmanager).
3. Put the [Lua script](v1.0/trollfxBcf2000.lua) and [INI](v1.0/trollfxBcf2000.ini) in the Force's user `Force Documents/Devices/TROLLfx BCF2000/` directory and enable Unverified Controller Scripts. Reconnect the BCF with the saved preset selected.

V1.0 promotes the exact hardware-verified V0.6 script; its on-screen label remains V0.6. Existing V0.6 users do not need to change anything. The included preset installer passed offline tests but needs independent physical testing.

## Features

- Eight motor faders with bidirectional volume, send A–D and context-sensitive Force Q-Link feedback.
- Four independent encoder groups for pan and sends, plus mute/select buttons.
- Exact clip-matrix horizontal tracking, bank gestures and flashing send/bank indicators.
- Six dancing-fader patterns with speed/pattern encoders and mixer protection.
- Corrected physical Q-Link ordering: first bank confirmed on Hype Screen mode; second bank inferred and manually selectable. Auto-follow of the native Q-Link bank is not implemented.

## Archive

[V0.6](v0.6/) · [V0.5](v0.5/) · [V0.4](v0.4/) · [V0.3](v0.3/) · [V0.2](v0.2/) · [V0.1](v0.1/) · [Original roadmap](docs/ROADMAP.md).

Official references: [MPC controller scripting SDK](https://github.com/inmusic-software/mpc-sdk/tree/main/features/code/midi-controller-scripts), [API reference](https://github.com/inmusic-software/mpc-sdk/blob/main/features/code/midi-controller-scripts/docs/api-reference.md), [BCF2000 manual](https://cdn-media.empowertribe.com/f7ed6841b8a24e4593da9e014e30e13c/BCF2000_BCR2000_M_EN.pdf), [BC Manager](https://mountainutilities.eu/bcmanager).
