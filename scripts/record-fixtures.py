#!/usr/bin/env python3
"""Records one kernel record of each type from this process, which is synthetic, into vitals/fixtures_tests.blood.
Run again only when macOS changes a layout. Runs of zero bytes are written as zN."""
import ctypes, os, pathlib, re, shutil, socket

libc, folder = ctypes.CDLL(None), "/tmp/venogram-fixture"
os.makedirs(folder, exist_ok=True)
held = open(f"{folder}/open file.txt", "w")
listener = socket.create_server(("127.0.0.1", 48101)); client = socket.socket(); client.bind(("127.0.0.1", 48102)); client.connect(("127.0.0.1", 48101))
listener6 = socket.create_server(("::1", 48103), family=socket.AF_INET6); client6 = socket.socket(socket.AF_INET6); client6.bind(("::1", 48104)); client6.connect(("::1", 48103))
datagram = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); datagram.bind(("127.0.0.1", 48105)); datagram.connect(("127.0.0.1", 9))

def info(flavor, size): b = ctypes.create_string_buffer(size); assert libc.proc_pidinfo(os.getpid(), flavor, ctypes.c_uint64(0), b, size) == size; return b.raw
def fd(n, flavor, size): b = ctypes.create_string_buffer(size); assert libc.proc_pidfdinfo(os.getpid(), n, flavor, b, size) == size; return b.raw
def usage(): b = ctypes.create_string_buffer(296); assert libc.proc_pid_rusage(os.getpid(), 4, b) == 0; return b.raw
def aligned(b): return "".join(re.sub(r"^(?:00)+$", lambda m: f"z{len(m[0]) // 2}.", b[i:i + 8].hex()) for i in range(0, len(b), 8))

records = {"SHORT_BSD_RECORD": info(13, 64), "UNIQUE_ID_RECORD": info(17, 56), "USAGE_RECORD": usage(), "FILE_RECORD": fd(held.fileno(), 2, 1200),
    "TCP4_RECORD": fd(client.fileno(), 3, 792), "TCP6_RECORD": fd(client6.fileno(), 3, 792), "UDP_RECORD": fd(datagram.fileno(), 3, 792), "LISTEN_RECORD": fd(listener.fileno(), 3, 792)}
out = ["/// Recorded by scripts/record-fixtures.py from a synthetic process. zN. stands for N zero bytes.", "namespace vitals", "",
       f"const FIXTURE_PID: i32 = {os.getpid()}", f"const FIXTURE_PARENT: i32 = {os.getppid()}"]
out += [f'const {name}: str = "{aligned(b)}"' for name, b in records.items()]
pathlib.Path(__file__).parent.parent.joinpath("vitals/fixtures_tests.blood").write_text("\n".join(out) + "\n")
shutil.rmtree(folder)
