#!/usr/bin/env python3
"""Pass the Fn key on to tiny-dfr, which draws the Touch Bar.

keyd takes over the keyboard and sends Fn as code 254, because its virtual keyboard has no
KEY_FN (464). tiny-dfr waits for KEY_FN, so the Touch Bar never switches. This makes a second
virtual keyboard with one key, KEY_FN. See https://github.com/rvaiya/keyd/issues/791.

The kernel is told to hand over nothing but code 254, so other keys never reach this script.
"""
import ctypes
import fcntl
import glob
import os
import struct
import sys
import time

KEYD_FN, KEY_FN = 254, 464
EV_SYN, EV_KEY = 0, 1
EVIOCSMASK = 0x40104593
UI_SET_EVBIT, UI_SET_KEYBIT, UI_DEV_CREATE = 0x40045564, 0x40045565, 0x5501
EVENT = struct.Struct("llHHi")


def find_keyboard(timeout=10):
    """keyd creates its keyboard a moment after it starts."""
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        for path in glob.glob("/sys/class/input/event*/device/name"):
            try:
                with open(path) as f:
                    name = f.read().strip()
            except OSError:
                continue
            if name == "keyd virtual keyboard":
                return "/dev/input/" + path.split("/")[4]
        time.sleep(0.2)
    sys.exit("keyd virtual keyboard not found")


def allow_only(fd, kind, codes, size):
    """Of the events of this kind, receive only these codes. Kind 0 selects the kinds.
    The kernel wants the size in whole 8-byte words."""
    bits = ctypes.create_string_buffer(size)
    for code in codes:
        bits[code // 8] = bits.raw[code // 8] | 1 << code % 8
    fcntl.ioctl(fd, EVIOCSMASK, struct.pack("IIQ", kind, size, ctypes.addressof(bits)))


def make_fn_key():
    fd = os.open("/dev/uinput", os.O_WRONLY)
    fcntl.ioctl(fd, UI_SET_EVBIT, EV_KEY)
    fcntl.ioctl(fd, UI_SET_KEYBIT, KEY_FN)
    # struct uinput_user_dev: name, bus (virtual), vendor, product, version, no axes
    os.write(fd, struct.pack("80s4HI256i", b"keyd Fn key", 6, 0, 0, 1, 0, *[0] * 256))
    fcntl.ioctl(fd, UI_DEV_CREATE)
    return fd


def translate(data):
    """Turn events read from keyd into events for the Fn key."""
    out = b""
    for _, _, kind, code, value in EVENT.iter_unpack(data):
        if kind == EV_KEY and code == KEYD_FN and value in (0, 1):
            out += EVENT.pack(0, 0, EV_KEY, KEY_FN, value) + EVENT.pack(0, 0, EV_SYN, 0, 0)
    return out


def main():
    source = os.open(find_keyboard(), os.O_RDONLY)
    allow_only(source, EV_KEY, [KEYD_FN], 96)
    allow_only(source, EV_SYN, [EV_SYN, EV_KEY], 8)
    target = make_fn_key()
    print("Fn is passed on to the Touch Bar", flush=True)
    while True:
        try:
            out = translate(os.read(source, EVENT.size * 64))
        except OSError as e:
            sys.exit(f"keyd keyboard is gone: {e}")  # systemd starts us again if keyd runs
        if out:
            os.write(target, out)


if __name__ == "__main__":
    main()
