#!/usr/bin/python3 -I
"""Native messaging host for the Bamboo Tab Tag extension.

Answers {"cmd": "get"} with bamboo's per-window input modes, read from
~/.config/ibus-bamboo/ibus-bamboo.config.json. Read-only.
Protocol: each message is a 4-byte native-endian length + UTF-8 JSON.
"""
import json
import os
import struct
import sys

CONFIG = os.path.join(
    os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"),
    "ibus-bamboo", "ibus-bamboo.config.json")


def read_message():
    raw = sys.stdin.buffer.read(4)
    if len(raw) < 4:
        return None
    (n,) = struct.unpack("=I", raw)
    return json.loads(sys.stdin.buffer.read(n).decode("utf-8"))


def send_message(obj):
    data = json.dumps(obj, ensure_ascii=False).encode("utf-8")
    sys.stdout.buffer.write(struct.pack("=I", len(data)) + data)
    sys.stdout.buffer.flush()


def handle(msg):
    if not isinstance(msg, dict) or msg.get("cmd") != "get":
        return {"ok": False, "error": "unknown command"}
    try:
        with open(CONFIG, encoding="utf-8") as f:
            cfg = json.load(f)
    except (OSError, ValueError) as e:
        return {"ok": False, "error": "cannot read %s: %s" % (CONFIG, e)}
    return {
        "ok": True,
        "mapping": cfg.get("InputModeMapping") or {},
        "defaultMode": cfg.get("DefaultInputMode"),
    }


def main():
    while True:
        msg = read_message()
        if msg is None:
            return
        send_message(handle(msg))


if __name__ == "__main__":
    main()
