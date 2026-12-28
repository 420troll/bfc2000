# TROLLfx BCF2000 V1.0

First stable release — December 28, 2026. Official Akai Force 3.11 controller scripting interface 1.0. V1.0 promotes the exact V0.6 Lua/INI pair without changing the tested code. Its status message still says V0.6; there is no need to replace a working V0.6 installation.

## 1. Program the BCF2000

This release includes the physical controller preset, not just the Force script.

**Requirements:** BCF2000 in standard programmable B-Control USB mode (not Mackie emulation), connected by USB to a computer with Python 3. Use the main MIDI port, not port 2 or 3. Disconnect it from the Force while programming. Close any other MIDI applications using it.

Download the repository (Code > Download ZIP) or clone it, then open a terminal in `v1.0/preset` and run:

```sh
python -m pip install mido python-rtmidi
python install_preset.py
```

On systems where the command is called python3, use python3 instead. The installer detects the main BCF2000 input/output, asks for one preset slot (1–32) and requires typing the exact STORE confirmation. It saves backups of the edit buffer and selected slot to your home folder's `TROLLfx-BCF2000-backups`, sends each command with an acknowledgement, verifies all specified control settings against the edit buffer, stores only that slot, verifies the stored preset and recalls it. No firmware changes. No other memory slots are intentionally written. Keep the backups; do not retry a failed install blindly.

With several MIDI ports, run `python install_preset.py --list` and use `--input "exact name" --output "exact name"`. You can specify `--slot 1` to skip the slot prompt, but confirmation is still required.

Prefer a preset editor? Import [the BCL text preset](preset/TROLLfx-Force-V02.txt) with [BC Manager](https://mountainutilities.eu/bcmanager). Back up your unit first, send only the intended preset, and store it in one chosen slot. The preset name says V02 because the verified CC mapping has remained unchanged since V0.2.

## 2. Install on Force

Copy [Lua](trollfxBcf2000.lua) and [INI](trollfxBcf2000.ini) together into the user drive's `Force Documents/Devices/TROLLfx BCF2000/` folder (tested path: `/sdcard/Force Documents/Devices/TROLLfx BCF2000/`). Enable Enhancements and Unverified Controller Scripts in Preferences. Toggle Unverified Controller Scripts off/on to reload. Connect the BCF by USB and select the programmed preset. It uses MIDI channel 16 and USB MIDI 1; DIN routing on ports 2/3 is untouched. No plugin loading or modified firmware required.

## 3. Controls

| Surface | Control |
|---|---|
| Motor faders | Volume, four sends, or context-following Q-Links |
| Encoder groups A/B/C/D | Pan, send A, send B, send C/D |
| Upper/lower track buttons | Mute/select |
| Bottom-right four-button cluster: top-left | Single: send A on faders; double: send B |
| Top-right | Single: send C; double: send D |
| Bottom-left | Single: volume; double: toggle rotary group D between sends C/D |
| Bottom-right | Q-Link mode; subsequent tap switches bank; solid/flash indicates bank 1/2 |
| Left pair / right pair | Previous / next eight tracks |
| Bottom pair held ~650 ms | Enter/exit Dance mode |
| Dance encoder 1 / 2 | Speed / pattern; all rings animate |

Dance has six patterns (Wave, Chase, Flip-flop, Pairs, Staircase, Bounce), no mixer writes and a bounded motor rate. The clip matrix scroll follows one column at a time.

## Verification and scope

- User verified V0.1/V0.2 motor and mixer behavior and confirmed V0.6 Hype Screen-mode Q-Link alignment on physical Force/BCF2000 hardware.
- Identical V1.0 Lua SHA-256: `1a06b94634edd9f554dda759879024f2da58b73bde43eba6e739fde5a773055f`.
- Official script checker: zero warnings/errors. Lua 5.4 regression: passed. Preset definition validated (60 mapped CCs, eight motor faders, 8 pan and 24 bar rings). Installer offline tests: five passed; new public installer not yet run against physical hardware. The BCL upload/readback protocol was used earlier on the user's BCF.
- First Q-Link bank physical permutation verified via Hype. Second bank inferred and still needs hardware verification. Bank switching is explicit, not automatically synchronized with the native knob bank; mixer-specific scrolling and other synth pages need independent verification.
- Function-key lights STORE/LEARN/EDIT/EXIT remain local functions; no programmable LEDs added there.

Run the controller tests from repository root: `python tests/run_lua54.py tests/test_v06.lua`. Run installer tests in the preset directory: `python test_installer.py`.

Earlier versions remain in their original directories.
