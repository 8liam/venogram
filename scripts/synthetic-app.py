#!/usr/bin/env python3
"""A process for tests: a child, a busy loop, an open temporary file, loopback sockets. Nothing of the person's.
Usage: scripts/synthetic-app.py DIR [BUSY_SHARE] [few]
Makes DIR/ready once everything is open. Each line on standard input opens one more file and one more connection.
BUSY_SHARE is the part of one core to use, 0.3 by default. With "few" it starts with one connection, which
leaves places free in the glass. It ends when standard input closes."""
import os, select, socket, subprocess, sys, time

folder, busy = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 0.3
os.makedirs(folder, exist_ok=True)
files, sockets = [open(os.path.join(folder, "draft notes.txt"), "w")], []
files[0].write("synthetic\n"); files[0].flush()

def pair(host, family):
    listener = socket.create_server((host, 0), family=family)
    client = socket.create_connection(listener.getsockname()[:2])
    server, _ = listener.accept()
    sockets.extend((listener, client, server))
    return client, server

few = "few" in sys.argv
links = [pair("127.0.0.1", socket.AF_INET)] + ([] if few else [pair("::1", socket.AF_INET6)])
if not few: datagram = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); datagram.connect(("127.0.0.1", 9)); sockets.append(datagram)
# The child holds the read end of a pipe, so it ends with this process.
child = subprocess.Popen(["/bin/cat"], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, close_fds=True)
open(os.path.join(folder, "ready"), "w").close()

extra = 0
while True:
    begun = time.monotonic()
    while time.monotonic() - begun < 0.05 * busy: sum(i * i for i in range(500))
    for client, server in links[:1] + links[1 if few else 2:]:
        client.send(b"x" * 400); server.recv(4096)
    readable, _, _ = select.select([sys.stdin], [], [], 0.05 * (1 - busy) + 0.001)
    if readable:
        if not sys.stdin.readline(): break
        extra += 1
        files.append(open(os.path.join(folder, f"export {extra}.pdf"), "w"))
        links.append(pair("127.0.0.1", socket.AF_INET))
child.stdin.close(); child.wait()
