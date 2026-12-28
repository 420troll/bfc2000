#!/usr/bin/env python3
"""Install the TROLLfx Force V1.0 preset on a BCF2000 in standard B-Control mode.

Requires mido and python-rtmidi. Only the explicitly confirmed slot is stored.
This is preset programming, not a firmware update.
"""
from __future__ import annotations

import argparse
from datetime import datetime
from pathlib import Path
import sys
import time

PRESET = Path(__file__).with_name("TROLLfx-Force-V02.txt")
HEADER = (0x00, 0x20, 0x32, 0x7F, 0x14)
EXPECTED_CCS = list(range(20, 28)) + list(range(32, 84))


def choose_port(names, explicit=None):
    def eligible(name):
        n=name.lower()
        return "bcf2000" in n and not any(x in n for x in
            ("port 2", "port 3", "midi 2", "midi 3", "midiin2", "midiout2", "midiin3", "midiout3"))
    if explicit:
        if explicit not in names:
            raise RuntimeError(f"Port not found: {explicit}. Run --list.")
        if not eligible(explicit):
            raise RuntimeError("Refusing a port not identified as the BCF2000 main USB MIDI port.")
        return explicit
    matches = [n for n in names if eligible(n)]
    if len(matches) != 1:
        raise RuntimeError(f"Cannot uniquely identify USB MIDI port 1: {matches}. Use --list and explicit --input/--output.")
    return matches[0]


def block_map(lines):
    blocks = {}
    current = None
    for line in lines:
        line = line.strip()
        if line.startswith("$"):
            current = line
            if current in blocks:
                raise RuntimeError(f"Duplicate BCL section: {current}")
            blocks[current] = []
        elif current and line:
            blocks[current].append(line)
    return blocks


def validate(lines, reference):
    """Require all relevant preset fields; ignore unrelated defaults added by firmware."""
    wanted, actual = block_map(reference), block_map(lines)
    for block, fields in wanted.items():
        if block not in actual:
            raise RuntimeError(f"Readback is missing {block}")
        for field in fields:
            # .init is an editor command, not a stored setting. Ignore display name padding.
            if field in (".init",):
                continue
            if field.startswith(".name "):
                name = field.split("'", 2)[1].strip()
                if not any(x.startswith(".name ") and x.split("'", 2)[1].strip() == name for x in actual[block]):
                    raise RuntimeError(f"Preset name mismatch: {actual[block]}")
                continue
            if field not in actual[block]:
                raise RuntimeError(f"Readback mismatch: {block}, expected {field}")
    ccs = [int(line.split()[3]) for line in reference if line.startswith(".easypar CC ")]
    if ccs != EXPECTED_CCS:
        raise RuntimeError("Bundled preset does not match the expected 60-control map.")
    if any(line.startswith("$store") for line in reference):
        raise RuntimeError("Bundled preset must not contain a store command.")


def received(inp, timeout):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        for msg in inp.iter_pending():
            yield msg
        time.sleep(0.005)


def is_bcf(msg, command):
    return (msg.type == "sysex" and len(msg.data) >= 6
            and tuple(msg.data[:3]) == HEADER[:3]
            and msg.data[4] == HEADER[4] and msg.data[5] == command)


def send_chain(mido, inp, out, lines, timeout=2):
    list(inp.iter_pending())
    for index, line in enumerate(lines):
        raw = line.encode("ascii")
        out.send(mido.Message("sysex", data=HEADER+(0x20,index//128,index%128)+tuple(raw)))
        for msg in received(inp, timeout):
            if is_bcf(msg, 0x21) and len(msg.data)==9 and msg.data[6]*128+msg.data[7]==index:
                if msg.data[8] != 0:
                    raise RuntimeError(f"BCF rejected BCL line {index+1}: {line} (error {msg.data[8]})")
                break
        else:
            raise RuntimeError(f"No BCF acknowledgement for line {index+1}: {line}")
        time.sleep(.015)
    print(f"BCF acknowledged {len(lines)} BCL lines.", flush=True)


def dump(mido, inp, out, which, target, timeout=12):
    list(inp.iter_pending())
    out.send(mido.Message("sysex", data=HEADER+(0x40,which)))
    lines, wire = [], bytearray()
    for msg in received(inp, timeout):
        if not is_bcf(msg, 0x20) or len(msg.data)<9:
            continue
        index = msg.data[6]*128+msg.data[7]
        if index != len(lines):
            raise RuntimeError(f"Non-contiguous preset dump at line {index+1}. No unverified write.")
        line = bytes(msg.data[8:]).decode("ascii").strip()
        lines.append(line)
        wire.extend(msg.bytes())
        if line == "$end":
            target.with_suffix(".txt").write_text("\n".join(lines)+"\n", encoding="ascii")
            target.with_suffix(".syx").write_bytes(wire)
            print(f"Saved {target.name}: {len(lines)} BCL lines.", flush=True)
            return lines
    raise RuntimeError(f"No complete BCF2000 readback for {target.name}.")


def program(mido, inp, out, slot, folder, reference):
    # Protect both the current edit buffer and the chosen nonvolatile preset.
    dump(mido, inp, out, 127, folder/"before-edit-buffer")
    dump(mido, inp, out, slot-1, folder/f"before-slot-{slot:02d}")
    send_chain(mido, inp, out, reference)
    validate(dump(mido, inp, out, 127, folder/"after-edit-buffer"), reference)
    print("Edit buffer verified. Storing chosen slot only.", flush=True)
    send_chain(mido, inp, out, ["$rev F1", f"$store {slot}", "$end"])
    validate(dump(mido, inp, out, slot-1, folder/f"after-slot-{slot:02d}"), reference)
    send_chain(mido, inp, out, ["$rev F1", f"$recall {slot}", "$end"])
    print(f"SUCCESS: preset {slot:02d} stored, verified, and recalled.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--list", action="store_true", help="List MIDI input/output ports; no writes.")
    parser.add_argument("--input", help="Exact name of BCF2000 USB MIDI input port 1.")
    parser.add_argument("--output", help="Exact name of BCF2000 USB MIDI output port 1.")
    parser.add_argument("--slot", type=int, choices=range(1,33), metavar="1-32", help="Preset slot to replace; otherwise prompt.")
    args = parser.parse_args()
    try:
        import mido
    except ImportError:
        raise RuntimeError("Install dependencies: python -m pip install mido python-rtmidi")
    inputs, outputs = mido.get_input_names(), mido.get_output_names()
    if args.list:
        print("Inputs:", *inputs, sep="\n  ")
        print("Outputs:", *outputs, sep="\n  ")
        return
    input_name, output_name = choose_port(inputs,args.input), choose_port(outputs,args.output)
    lines = PRESET.read_text(encoding="ascii").splitlines()
    validate(lines, lines)
    slot = args.slot if args.slot else int(input("Choose BCF preset slot to replace (1-32): "))
    if not 1 <= slot <= 32:
        raise RuntimeError("Invalid preset slot (must be 1-32).")
    print(f"Input: {input_name}\nOutput: {output_name}\nSlot {slot:02d} will be overwritten after backup.")
    if input(f"Type STORE {slot:02d} to continue: ").strip() != f"STORE {slot:02d}":
        print("Cancelled. No MIDI data sent.")
        return
    folder = Path.home()/"TROLLfx-BCF2000-backups"/datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    folder.mkdir(parents=True)
    print(f"Backup folder: {folder}",flush=True)
    with mido.open_input(input_name) as inp, mido.open_output(output_name) as out:
        program(mido,inp,out,slot,folder,lines)
    print("Reconnect the BCF2000 to Force via USB MIDI 1 using the stored preset.")


if __name__ == "__main__":
    try:
        main()
    except (Exception, KeyboardInterrupt) as exc:
        print(f"Stopped: {exc}. Do not retry blindly; preserve any backups.", file=sys.stderr)
        sys.exit(1)
