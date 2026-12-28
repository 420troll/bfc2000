# V0.4 — dance expansion + Screen Q-Link diagnostic

2026-12-28 · Akai Force official controller script API 1.0.

Test build. Based on hardware-tested V0.3. The existing BCF preset and MIDI configuration remain unchanged. Installed Lua SHA-256: `57ebf16b30ccafc7f7669178a5aa595a090b41183c8be8a9f553db71a8676195`. V0.3 backup remains on the Force.

## Dance
Hold both bottom-right assignable buttons for 650 ms to enter or exit. While dancing:
- Encoder 1, any group: speed from 0.25x to 1.75x.
- Encoder 2, any group: select Wave, Chase, Flip-flop, Pairs, Staircase or Bounce.
- Their rings display the controls rather than animating. Other rings, faders and mapped button LEDs dance.
- All mixer/plug-in writes are blocked. Motor commands are limited to 4 CC steps per 30 ms timer tick during the demo. Normal feedback restores on exit.
- STORE/LEARN/EDIT/EXIT function key LEDs remain unchanged; the BCF preset would need to switch function keys to programmable buttons 53–56, which also disables those local panel functions. Do not change the preset until a revised preset is tested.

## Screen Q-Link investigation
User reported mismatched fader slots and positions on synth screens. This test build does not claim to fix that mapping. In Q-Link mode, a throttled, changed-only journal trace (TROLLfx-QLINK-04) compares Force and generic control-surface Q-Link namespaces, exposing names, normalized positions, raw values and display strings. It adds no mixer writes. This is intended for short diagnostic sessions. Test with native Force knobs 1 through 8, especially first/last, and compare the visible target labels; then verify fader feedback and absolute writes on separate synth pages.

## Validation
Official strict script checker: zero warnings/errors, syntax and behavior exercised using Lua 5.4 shared library. Previous V0.3 tests preserved. V0.4 regression includes all six demo patterns, three speed settings, motor movement bounds, no host writes in demo, and state restoration. Run `python3 tests/run_lua54.py tests/test_v04.lua` at repo root. Actual Screen Q-Link diagnosis and extra physical LEDs still pending.
