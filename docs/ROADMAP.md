# Roadmap and API notes

## V0.2 — mixer expansion

- Preserve V0.1 volume/fader behavior, sync on load and project changes, and never write volume just because a motor reports its target.
- Bank by eight normal tracks; clamp bank to available tracks. Handle bank changes and missing tracks without spurious writes. Motors receive target volume from the active bank.
- Pan encoders with **center-out PAN LED rings**. Read and write `mpc.tracks.normalTracks[index].Pan` (0..1; 0.5 is center). Center dot at 0.5; indicate displacement as pan moves left/right.
- Send page 1–4 from `Send1`…`Send4` (0..1). LED rings use a progressive BAR display.
- Mute buttons using `Mute`, maintain LEDs from the authoritative Force state.
- Select track buttons using `mpc.tracks.SelectTrack(trackIndex)`, and read normal track `Selected` for indication. No rec-arm or solo.
- Script mode change should show a short `mpc.ui.ShowTUIFeedback` notice, without changing native Force Q-Link assignments.
- Preserve BCF hardware DIN routing; use USB MIDI 1 for control/feedback.

## V0.3 — follow mode & macros

The SDK documents `device.mappings.controlSurface.qlinks.AddInfiniteCCToQLink` for relative encoders; `mpc.force.qlinks[index].TargetName`, `ValueString`, `GetPosition()`, `Twist()`, and `SetPosition()`. Following the native mapped Q-Links appears possible, but requires testing alongside Force's own knobs, BCF MIDI encoder format, scaling, and state updates.

- **Q-Link FOLLOW:** 8 encoders map to Force's eight Q-Links while faders remain mixer controls. Display LED rings based on Q-Link positions only when verified.
- **Manual macros:** intentional user-defined parameters, not auto-detection of every VST/plugin parameter. Investigate SDK-exposed mappings and persistence separately.
- **Screen-feedback option:** `mpc.ui.ShowTUIFeedback(primary, secondary)` for brief controller mode popups. Do not assume the SDK can overwrite or alternate the Force's physical Q-Link OLED text. Q-Link target and value labels appear read-only, and Q-Link mode is not exposed by MPC 3.11 API.

## BCF MIDI mapping

Existing programmed preset 01 is only confirmed for eight motor faders: MIDI channel 16, CC 20…27. **Other controls have not yet been assigned a verified MIDI message layout.** Before shipping V0.2, read back the BCF preset or capture its controls, then explicitly program encoder CCs, mode buttons and LEDs. Do not guess CC/note addresses; encode them in one documented mapping table. Distinguish feedback to encoder ring from incoming encoder events. Keep motors on USB MIDI 1.

## Hardware validation checklist

1. Preserve working V0.1 and full preset 01 BCL backup.
2. Verify raw BCF encoder/button MIDI addresses, ring-mode BCL, and output LED messages.
3. Test bank 1/2 and empty slots, force track add/remove and new project.
4. Test force-side pan/send parameter updates and physical encoder turns in both directions.
5. Test mute/select LED behavior and track selection without accidental rec-arm.
6. Test Force Q-Link screen labels remain unchanged during SEND/PAN operations.
7. Only after tests, ship V0.2 release and deploy to Force.
