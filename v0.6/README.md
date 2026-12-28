# V0.6 — corrected physical Q-Link order

2026-12-28 · Force 3.11, official script API 1.0. Installed Lua SHA-256: 1a06b94634edd9f554dda759879024f2da58b73bde43eba6e739fde5a773055f. V0.5 remains as a rollback.

## Root cause and fix

The Force and generic MPC control-surface Lua namespaces each report 16 identical virtual Q-Links. In Hype Macro Screen mode the hardware OLEDs were observed (user photo) in this physical order: Osc Mix, Osc Select, Osc Adjust, Macro 1, Macro 2, Macro 3, LFO Rate, LFO Depth. Matching the V0.4 journal snapshot gives zero-based slots 12, 8, 4, 0, 13, 9, 5, 1. The previous linear mapping was wrong. The same permutation is used for both fader writes and feedback, with no hardcoded instrument labels, so screen parameters may change dynamically.

Bank 2 is inferred from remaining grid columns: 14, 10, 6, 2, 15, 11, 7, 3. Confirm with second bank OLEDs. Tap BCF bottom-right button again to toggle manual bank; solid first, flash second. The SDK has no documented native-bank getter, so automatic bank follow is still not implemented. The low-rate TROLLfx-QLINK-06 journal message reports physical fader target labels when they change.

All V0.5 demo and mixer behavior retained. Strict SDK checker passed with zero warnings/errors; Lua 5.4 mock regression passed, explicitly checking all 16 reordered reads and writes, bank changes and demo isolation. Run `python3 tests/run_lua54.py tests/test_v06.lua` at repo root. Actual V0.6 reload and physical feedback still need testing.
