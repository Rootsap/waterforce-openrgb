# waterforce-openrgb

Control the **GIGABYTE AORUS WATERFORCE X** AIO liquid cooler (USB `1044:7a4d`, "Castor3") on
Linux – from the command line or from [OpenRGB](https://openrgb.org), which does not support
this cooler natively.

- **`waterforce-rgb`** – small CLI: set the pump-head LEDs (14 effects, colours, speed,
  brightness).
- **`waterforce-openrgb-bridge`** – a tiny OpenRGB SDK server. OpenRGB connects to it and
  shows the cooler as two normal devices:
  - **AORUS WATERFORCE X** – LED effects, colours, speed, brightness;
  - **AORUS WATERFORCE X - display** – LCD layout (Enthusiast 01–05, Function, Custom video),
    the data item shown (CPU temp, clock, pump/fan RPM, liquid temp, …) and layout colours.

  It also feeds the LCD live CPU data, which GIGABYTE Control Center does on Windows, and
  restores the last settings on every start.

No dependencies beyond Python 3 – it writes to `/dev/hidrawN` directly. OpenRGB itself is not
modified.

> Not affiliated with or endorsed by GIGABYTE. Use at your own risk.

## Safety

The protocol was reverse-engineered from USB captures of GIGABYTE Control Center
([`captures/`](captures), documented in [`docs/PROTOCOL.md`](docs/PROTOCOL.md)).
The tools only send packet shapes that GCC itself sends, with one exception: the LCD
colour command `99 e4`, taken from [aorus-lcd](https://github.com/devn1kov/aorus-lcd) and
verified on hardware. **Pump, fan and firmware commands are never sent.** The kernel's
`waterforce` hwmon driver (pump/fan RPM, coolant temperature in `sensors`) keeps working.

## Requirements

- Linux, Python 3.8+
- For the bridge: OpenRGB with SDK client support (tested with OpenRGB 1.0+ git `0f8f2dc`;
  the bridge speaks SDK protocol 3, which newer clients negotiate down to)
- Tested on one WATERFORCE X unit. The X240/X280/X360 share the USB ID; reports for other
  sizes are welcome.

## Install

```bash
git clone https://github.com/Rootsap/waterforce-openrgb.git
cd waterforce-openrgb
./install.sh
```

`install.sh` copies the scripts to `~/.local/bin`, installs the udev rule (asks for `sudo`)
so you don't need root, enables the systemd **user** service for the bridge, and adds
`127.0.0.1:6743` as a client connection in OpenRGB. Close OpenRGB before running it (OpenRGB
rewrites its settings on exit) – or add the connection yourself in OpenRGB's *Client* tab.

Uninstall with `./uninstall.sh`.

## Usage

### Command line

```bash
waterforce-rgb static ff0000                     # static red
waterforce-rgb pulse 00ff00 --speed 2 -b 50      # slow green pulse at 50 % brightness
waterforce-rgb rainbow
waterforce-rgb colorshift --colors ff0000,00ff00,0000ff
waterforce-rgb static --profile MyProfile        # colour of an OpenRGB profile
waterforce-rgb off
waterforce-rgb static ff0000 --dry-run           # print the packets, send nothing
```

Effects: `static pulse flash dflash gradient` (one colour), `cycle wave rainbow` (no colour),
`colorshift tricolor spin switch lego aurora` (palette of up to 8 colours), `off`.
Brightness 10–100, speed 2 (slowest) – 10.

> If you use the bridge, change the LEDs through OpenRGB instead: the bridge re-applies its
> own saved state when it restarts.

### OpenRGB

After installing, open OpenRGB: the two devices appear in the device list. Pick a mode,
colours, speed and brightness and click *Apply*. Save them in a profile as usual.

The bridge keeps its last settings in `~/.config/waterforce-rgb/state.json` and re-applies
them at start. To take the initial LED colour from an OpenRGB profile before anything is
saved, add `--profile <name>` to `ExecStart` in the service file.

```bash
systemctl --user status waterforce-openrgb-bridge    # is it running?
journalctl --user -u waterforce-openrgb-bridge -f    # what does it send?
```

Bridge options: `--host`, `--port`, `--profile`, `--no-display`, `--no-live-data`.

### Limitations

- The LED ring is one zone/one LED for OpenRGB (the protocol has no per-LED control), so
  OpenRGB's per-LED effects and audio visualisers cannot drive it.
- Custom text and custom video uploads are not supported (documented in
  [`docs/PROTOCOL.md`](docs/PROTOCOL.md) but not implemented). *Custom video* plays a video
  that is already on the cooler.
- Three live-data bytes are not identified yet; see the protocol notes.

## Captures

[`captures/`](captures) holds the USBPcap recordings this is based on (one setting change per
file, see the file names). Inspect them with Wireshark or `tools/dump-captures.py`:

```bash
python3 tools/dump-captures.py captures/02-static-red.pcapng
```

## Contributing

Captures from other WATERFORCE models, the fastest speed setting, or anything listed under
*Open questions* in the protocol notes are very welcome. Native support in OpenRGB would be
the best long-term home for this; the protocol notes should be enough to write an
OpenRGB controller.

## Credits

- [aorus-lcd](https://github.com/devn1kov/aorus-lcd) (MIT) – LCD layout colour command `99 e4`.
- Linux kernel `gigabyte_waterforce` hwmon driver and
  [FanControl.GigabyteWaterforce](https://github.com/brenoperucchi/FanControl.GigabyteWaterforce)
  – transport and status/pump/fan commands.
- [OpenRGB](https://gitlab.com/CalcProgrammer1/OpenRGB) – SDK protocol.

## License

MIT – see [LICENSE](LICENSE).
