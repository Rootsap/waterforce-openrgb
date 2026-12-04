#!/usr/bin/env bash
# Installs waterforce-rgb + waterforce-openrgb-bridge for the current user.
#  - scripts        -> ~/.local/bin
#  - udev rule      -> /etc/udev/rules.d   (asks for sudo)
#  - systemd unit   -> ~/.config/systemd/user (enabled and started)
#  - OpenRGB client -> adds 127.0.0.1:6743 to ~/.config/OpenRGB/OpenRGB.json
set -euo pipefail
cd "$(dirname "$0")"

BIN="$HOME/.local/bin"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
ORGB_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/OpenRGB/OpenRGB.json"

echo "==> Installing scripts to $BIN"
install -Dm755 bin/waterforce-rgb "$BIN/waterforce-rgb"
install -Dm755 bin/waterforce-openrgb-bridge "$BIN/waterforce-openrgb-bridge"

echo "==> Installing udev rule (sudo)"
sudo install -Dm644 udev/60-waterforce-rgb.rules /etc/udev/rules.d/60-waterforce-rgb.rules
sudo udevadm control --reload-rules
sudo udevadm trigger --attr-match=idVendor=1044 --attr-match=idProduct=7a4d || sudo udevadm trigger

echo "==> Installing and starting systemd user service"
install -Dm644 systemd/waterforce-openrgb-bridge.service "$UNIT_DIR/waterforce-openrgb-bridge.service"
systemctl --user daemon-reload
systemctl --user enable --now waterforce-openrgb-bridge.service

echo "==> Adding the bridge as an OpenRGB client connection"
if pgrep -x openrgb >/dev/null; then
    echo "    OpenRGB is running. Close it first (it rewrites its settings on exit),"
    echo "    then run this script again – or add 127.0.0.1 port 6743 in OpenRGB's 'Client' tab."
elif [ -f "$ORGB_CFG" ]; then
    cp "$ORGB_CFG" "$ORGB_CFG.bak-waterforce"
    python3 - "$ORGB_CFG" <<'EOF'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
clients = d.setdefault("Client", {}).setdefault("clients", [])
if not any(c.get("ip") == "127.0.0.1" and c.get("port") == 6743 for c in clients):
    clients.append({"ip": "127.0.0.1", "port": 6743})
json.dump(d, open(p, "w"), indent=4)
EOF
    echo "    done (backup: $ORGB_CFG.bak-waterforce)"
else
    echo "    $ORGB_CFG not found: start OpenRGB once and add 127.0.0.1 port 6743 in the 'Client' tab."
fi

echo
echo "Done. Test the LEDs:   waterforce-rgb static ff0000"
echo "Bridge status:        systemctl --user status waterforce-openrgb-bridge"
echo "Make sure $BIN is in your PATH."
