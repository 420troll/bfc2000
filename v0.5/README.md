# V0.5 — full-ring dance and Q-Link bank access (test)

2026-12-28. Official Force 3.11 controller script API 1.0. Installed SHA-256 b34db36a2e9714107ca0d6c4d906108e772fd8daf58d334ea969c435516962b6. V0.4 preserved as a rollback.

- All eight rings now animate in demo mode. For knobs 1 and 2, interpret absolute CC movement relative to the last animated feedback position, keeping independent speed/pattern state. Actual BCF encoder response still needs a physical check.
- Device journal confirms both SDK Q-Link namespaces expose the same 16 targets, not eight. Force manual documents two eight-knob banks. First tap bottom-right selects Q-Link; further taps switch raw slots 1–8 / 9–16. LED solid for first bank, flashes for second. SDK does not expose the current native knob bank; this is manual banking, and the physical OLED left-to-right mapping is not yet confirmed. No claim of automatic bank following. Diagnostics retained on Q-Link mode.
- All other mixer modes and demo isolation unchanged. No BCF preset update. STORE/LEARN/EDIT/EXIT stay local function keys for now.

Strict SDK checker passed (0 errors/warnings). Lua 5.4 regression tests passed, including both Q-Link banks, demo isolation, both control rings animated, and movement bounds. Run `python3 tests/run_lua54.py tests/test_v05.lua` at repo root.
