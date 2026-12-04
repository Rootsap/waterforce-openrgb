#!/usr/bin/env python3
"""Print the 0x99 packets in USBPcap pcapng captures (no Wireshark needed).
Usage: dump-captures.py [--all] FILE.pcapng ...   (--all also shows the periodic 99 e0 live data)"""
import struct, sys

def blocks(buf):
    off, le = 0, "<"
    while off + 12 <= len(buf):
        btype, blen = struct.unpack_from(le + "II", buf, off)
        if btype == 0x0A0D0D0A:
            bom = buf[off + 8:off + 12]
            le = "<" if bom == b"\x4d\x3c\x2b\x1a" else ">"
            blen = struct.unpack_from(le + "I", buf, off + 4)[0]
        yield btype, buf[off + 8:off + blen - 4], le
        off += blen

def packets(path):
    buf = open(path, "rb").read()
    for btype, body, le in blocks(buf):
        if btype == 6:  # EPB
            _, tsh, tsl, cap, _ = struct.unpack_from(le + "IIIII", body, 0)
            yield (tsh << 32 | tsl), body[20:20 + cap]
        elif btype == 3:  # SPB
            yield 0, body[4:]

def usb(pkt):
    hlen = struct.unpack_from("<H", pkt, 0)[0]
    func, info, bus, dev, ep, xfer, dlen = struct.unpack_from("<HBHHBBI", pkt, 14)
    return info & 1, dev, ep, xfer, pkt[hlen:hlen + dlen]

def trim(d):
    return d.rstrip(b"\x00")

if __name__ == "__main__":
    skip_e0 = "--all" not in sys.argv
    for path in [a for a in sys.argv[1:] if not a.startswith("--")]:
        print(f"=== {path.split('/')[-1]}")
        t0 = None
        for ts, pkt in packets(path):
            try:
                is_in, dev, ep, xfer, data = usb(pkt)
            except struct.error:
                continue
            if not data or data[0] != 0x99:
                continue
            if skip_e0 and data[1] == 0xE0:
                continue
            t0 = ts if t0 is None else t0
            d = "IN " if is_in else "OUT"
            print(f"{(ts - t0) / 1e6:8.3f} {d} ep{ep:02x} len={len(data):5d}  {trim(data).hex(' ')}")
