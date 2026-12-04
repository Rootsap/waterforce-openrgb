# GIGABYTE AORUS WATERFORCE X – USB protocol notes

Device: `1044:7a4d`, HID name "ITE Tech. Castor3" (the X240/X280/X360 share this ID).
Captured on Windows with USBPcap while GIGABYTE Control Center (GCC 25.07.21.01) changed
settings; see [`../captures`](../captures). All byte values below are hexadecimal.

Legend: **verified** = seen in our captures *and* reproduced on hardware by this project;
**seen** = seen in captures only; **external** = from another project, not in our captures.

## Transport

- One HID interface. Report descriptor: report ID `0x99`, input report of 255 bytes,
  output report of 6143 bytes. With the report ID that is **6144 bytes per OUT packet**
  (interrupt OUT, endpoint `0x02`) and 256 bytes per IN packet (endpoint `0x81`).
- Byte 0 is always `99`, byte 1 is the command, the rest is payload, zero padded.
- GCC leaves ~13 ms between packets.
- On Linux the kernel `waterforce` hwmon driver binds to the device; `/dev/hidrawN` is still
  available next to it, and both work at the same time.

## LEDs (pump head ring) – verified

A change is always sent as `c9` → (`cd` or `b0..b3`) → `b6`.

| Packet | Meaning |
|---|---|
| `99 c9 MM BB SS PP QQ` | mode `MM`, brightness `BB` (0–100), speed `SS`, `PP`/`QQ` see below |
| `99 cd RR GG BB` | one colour |
| `99 b0..b3 MM c1 c2` | palette: 2 colours (6 bytes) per packet, 8 colours in total; byte 2 repeats the mode |
| `99 b6` | apply |

Modes (`MM`):

| MM | Effect | Colour data | PP QQ |
|---|---|---|---|
| 01 | static | `cd` | 02 01 |
| 02 | pulse | `cd` | 02 01 |
| 03 | cycle | none | 02 01 |
| 04 | flash | `cd` | 02 01 |
| 05 | double flash | `cd` | 02 01 |
| 06 | gradient | `cd`, then a second `c9` with `PP = 0a` | 02 01 |
| 07 | colour shift | `b0..b3` | 08 02 |
| 08 | wave | none | 02 01 |
| 0a | rainbow | none | 02 01 |
| 0b | tricolour | `b0..b3` | 02 01 |
| 0c | spin | `b0..b3` | 02 01 |
| 0d | switch | `b0..b3` | 02 01 |
| 0e | lego | `b0..b3` | 02 01 |
| 0f | aurora | `b0..b3` | 02 01 |

- Brightness: `64` = 100 (max), `0a` = 10 (GCC minimum), `00` = LEDs off (GCC "off" is static
  with brightness 0).
- Speed: `0a` is GCC's default, `02` its slowest. The fastest value was not captured.
- `PP`/`QQ`: meaning unknown, sent exactly as GCC does.
- Mode `09` was not seen.
- With GCC's RGB Fusion sync enabled, GCC only sends `99 cd RR GG BB` (no `c9`/`b6`).

Example (static red): `99 c9 01 64 0a 02 01` · `99 cd ff 00 00` · `99 b6`.

## LCD (320×320)

### Layout – verified

`99 e7 MM` selects the layout: `01`–`05` Enthusiast 01–05, `06` Function, `0a` Custom video
(`07` Custom text was seen in a capture that is not published; `08`/`09` not seen).
About 0.2 s later GCC sends `99 e2 …` (below). For custom video GCC sent `99 b6` afterwards.

### Data item – verified

`99 e2 b2 b3 b4 b5 b6 b7 b8 b9 b10 b11` – one of `b2..b8` is `01`, the rest `00`:

| byte | item |
|---|---|
| 2 | CPU model |
| 3 | CPU clock |
| 4 | pump RPM |
| 5 | fan RPM |
| 6 | CPU temperature |
| 7 | CPU cores/threads ("14 core / 20 thread") |
| 8 | liquid temperature |

`b11` was `05` for Enthusiast 01 and in the Function data-item capture, `01` otherwise; its
meaning is unknown. When switching items GCC first sets the new item and then clears the old
one (two `e2` packets). Default per layout as GCC sends it: Enthusiast 01/02 none, 03 CPU
temperature, 04 and Function CPU model; Enthusiast 05 sends no `e2` (it queries `99 e9`).

`99 df` reads back the current `e2` bytes (reply `99 df …` on the IN endpoint) – seen.

### Layout colours

- `99 ea MM` → reply `99 ea MM c1 [c2]` reads the colours of a layout (**verified**).
  Enthusiast 01 and Function have one colour, Enthusiast 02–05 two. Defaults:
  `ff00ff` (01), `ff00ff 00ffff` (02–05), `00ffff` (Function).
- `99 e4 MM c1 [c2]` sets them (**external**: from
  [aorus-lcd](https://github.com/devn1kov/aorus-lcd); not seen in our captures).
  Verified on hardware by writing and reading back with `ea`: each layout keeps its own colours.

### Live data – partly verified

GCC sends `99 e0 01 TT HH GG gg CC xx 00 yy zz` every ~1.66 s. Without it the display has no
host data.

| byte | meaning |
|---|---|
| 2 | always `01` |
| 3 | CPU temperature (°C) |
| 4 | CPU threads (`14` = 20) |
| 5 | CPU clock, whole GHz |
| 6 | CPU clock, tenths of GHz |
| 7 | CPU cores (`0e` = 14) |
| 8 | **unknown** – 36–37 in the captures |
| 9 | `00` |
| 10 | **unknown** – 2–9 (CPU load?) |
| 11 | **unknown** – 34–47 |

The bridge fills bytes 8, 10 and 11 with average core temperature, CPU load and GPU
temperature, which fall in the same ranges; corrections welcome.

### Files (custom text / video) – seen, not implemented

From captures that are not published (they contain user content):

- `99 f1 01 SS SS SS SS NN <name>` opens a file upload (size big-endian, name length `NN`);
  `99 f2 XX <6141 bytes>` data blocks; `99 f1 03 …` (PNG) / `99 f1 04 …` (video) closes.
- GCC renders custom text itself into a 320×320 PNG (`_TXT_.png`) and converts videos to
  Matroska before upload.
- `99 d6` ↔ `99 d6 02 05` and `99 c2` ↔ `99 c2 64` look like status/progress (`64` = 100 %).
- `99 f3 03`, `99 f4 03` → file count, `99 f5 03 II` → file name; `99 fa 45` →
  `99 fa 04 <uint32 LE>` (free space?); `99 fd 0a` → `05 02`; after upload `99 f0 0a …` and
  `99 f6 0a …` (playlist?).

## Other commands (external, not used here)

From the Linux kernel driver `drivers/hwmon/gigabyte_waterforce.c` and the
[FanControl plugin](https://github.com/brenoperucchi/FanControl.GigabyteWaterforce):
`99 da` status request, `99 e5` pump mode, `99 e6` fan speed. This project never sends them.

## Open questions

- Speed range above `0a`; meaning of `PP`/`QQ` in `c9` and of `b11` in `e2`.
- Live-data bytes 8, 10, 11.
- Whether the X240/X280 have the same LED layout (only one unit was tested).
