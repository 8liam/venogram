#!/usr/bin/env python3
"""Usage: cpu-share.py PID SECONDS   Prints the CPU time a process used in that time, as a percentage of one core.
It asks the kernel from outside, so the process is not woken by being measured."""
import ctypes, sys, time

lib = ctypes.CDLL("/usr/lib/libproc.dylib")
base = (ctypes.c_uint32 * 2)(); ctypes.CDLL(None).mach_timebase_info(base)

def used(pid):
    # rusage_info_v0: a UUID of 16 bytes, then user and system time in mach units.
    info = (ctypes.c_uint64 * 64)()
    if lib.proc_pid_rusage(pid, 0, ctypes.byref(info)) != 0: sys.exit("no such process")
    return (info[2] + info[3]) * base[0] / base[1] / 1e9

pid, seconds = int(sys.argv[1]), float(sys.argv[2])
before, begun = used(pid), time.monotonic()
time.sleep(seconds)
print(f"{(used(pid) - before) / (time.monotonic() - begun) * 100:.4f}")
