"""Offline regression tests; never opens a real MIDI port."""
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest import TestCase, main
from unittest.mock import patch

import install_preset as p

LINES = p.PRESET.read_text(encoding="ascii").splitlines()


class TestInstaller(TestCase):
    def test_preset(self):
        p.validate(LINES, LINES)
        self.assertEqual(sum(l==".mode pan" for l in LINES),8)
        self.assertEqual(sum(l==".mode bar" for l in LINES),24)
        self.assertEqual(sum(l==".motor on" for l in LINES),8)
        mismatched=LINES.copy()
        mismatched[mismatched.index(".mode pan")]=".mode bar"
        with self.assertRaises(RuntimeError):
            p.validate(mismatched, LINES)

    def test_port(self):
        self.assertEqual(p.choose_port(["Other","BCF2000 port 1","BCF2000 port 2"]),"BCF2000 port 1")
        with self.assertRaises(RuntimeError):
            p.choose_port(["Other"])
        with self.assertRaises(RuntimeError):
            p.choose_port(["BCF2000 port 2"],"BCF2000 port 2")

    def test_order(self):
        calls=[]
        def dump(*args):
            calls.append(("dump",args[3]))
            return LINES
        def send(*args):
            calls.append(("send",args[3]))
        with TemporaryDirectory() as tmp, patch.object(p,"dump",side_effect=dump), patch.object(p,"send_chain",side_effect=send):
            p.program(None,None,None,7,Path(tmp),LINES)
        self.assertEqual(calls,[("dump",127),("dump",6),("send",LINES),("dump",127),
            ("send",["$rev F1","$store 7","$end"]),("dump",6),("send",["$rev F1","$recall 7","$end"])])

    def test_mismatch_does_not_store(self):
        edits=[]
        bad=LINES.copy()
        bad[bad.index(".motor on")]=".motor off"
        with TemporaryDirectory() as tmp, patch.object(p,"dump",side_effect=[LINES,LINES,bad]), patch.object(p,"send_chain",side_effect=lambda *args: edits.append(args[3])):
            with self.assertRaises(RuntimeError):
                p.program(None,None,None,7,Path(tmp),LINES)
        self.assertEqual(edits,[LINES])

    def test_ack_and_nack(self):
        sent=[]
        mido=SimpleNamespace(Message=lambda kind,data: SimpleNamespace(type=kind,data=data))
        inp=SimpleNamespace(iter_pending=lambda:[])
        out=SimpleNamespace(send=lambda msg:sent.append(msg.data))
        ack=lambda code:SimpleNamespace(type="sysex",data=p.HEADER+(0x21,0,0,code))
        with patch.object(p,"received",return_value=iter([ack(0)])):
            p.send_chain(mido,inp,out,["$rev F1"])
        self.assertEqual(sent[0],p.HEADER+(0x20,0,0)+tuple(b"$rev F1"))
        with patch.object(p,"received",return_value=iter([ack(1)])):
            with self.assertRaises(RuntimeError):
                p.send_chain(mido,inp,out,["$rev F1"])
        with patch.object(p,"received",return_value=iter([])):
            with self.assertRaises(RuntimeError):
                p.send_chain(mido,inp,out,["$rev F1"])


if __name__=="__main__":
    main()
