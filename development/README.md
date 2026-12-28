# BCF2000 V0.2 — Development notes

This branch is for changes after the **hardware-verified V0.1**. The original `v0.1/` is the known-good recovery package.

## Work package A — no changes to Force yet

1. Capture and document physical MIDI message addresses for each endless encoder, buttons and group/bank keys on the BCF2000.
2. Back up preset 01 and make the new hardware map in a **separate BCF preset** during discovery if necessary, without overwriting the working preset.
3. Confirm BCL LED ring settings for PAN (center-out) and BAR (send level) and LED feedback messages.
4. Implement banked faders, mute/select, pan and send pages behind a tested controller script with SDK-mocked tests.
5. Verify the script on the Force only after isolated tests.

## Official MPC SDK grounding

- `mpc.tracks.normalTracks.Count.value`, zero-based track indexing.
- `track.Volume`, `track.Pan`, `track.Mute`, `track.Selected`, `track.Send1`…`track.Send4`.
- `mpc.tracks.SelectTrack(index)` for track selection.
- `mpc.ui.ShowTUIFeedback()` for transient controller mode status.
- `mappings.controlSurface.qlinks.AddInfiniteCCToQLink()` and `mpc.force.qlinks[index].TargetName`, `GetPosition()` for experimental context-follow mode; requires hardware validation.

No documented method in the inspected MPC 3.11 API permits arbitrary writes to the Force Q-Link OLED label text. This remains a research item, not an implementation promise.

## Design invariant

**Faders always control banked track volume regardless of encoder mode.** Force Q-Links always keep their own mappings unless the user deliberately activates Q-Link FOLLOW on BCF. Keep BCF USB port 1 bidirectional and the external MIDI ports usable.
