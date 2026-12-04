#!/usr/bin/env bash
# Removes everything install.sh installed. Saved settings in ~/.config/waterforce-rgb are kept.
set -uo pipefail

UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
ORGB_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/OpenRGB/OpenRGB.json"

systemctl --user disable --now waterforce-openrgb-bridge.service 2>/dev/null
rm -f "$UNIT_DIR/waterforce-openrgb-bridge.service"
systemctl --user daemon-reload
rm -f "$HOME/.local/bin/waterforce-rgb" "$HOME/.local/bin/waterforce-openrgb-bridge"
sudo rm -f /etc/udev/rules.d/60-waterforce-rgb.rules && sudo udevadm control --reload-rules

if [ -f "$ORGB_CFG" ] && ! pgrep -x openrgb >/dev/null; then
    python3 - "$ORGB_CFG" <<'EOF'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
c = d.get("Client", {}).get("clients", [])
d.get("Client", {})["clients"] = [x for x in c if not (x.get("ip") == "127.0.0.1" and x.get("port") == 6743)]
json.dump(d, open(p, "w"), indent=4)
EOF
else
    echo "Remove the 127.0.0.1:6743 client connection in OpenRGB's 'Client' tab yourself."
fi
echo "Uninstalled. Saved settings remain in ${XDG_CONFIG_HOME:-$HOME/.config}/waterforce-rgb."
