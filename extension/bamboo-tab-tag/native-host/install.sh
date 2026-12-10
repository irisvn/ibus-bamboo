#!/usr/bin/env bash
# Register the native messaging host for Edge, Chrome and Chromium (per user).
#   native-host/install.sh            # install
#   native-host/install.sh --remove   # uninstall
set -euo pipefail

NAME=vn.bamboo.tab_tag
EXT_ID=binonjekblcmnahhlafblfnmlnlcakgh   # fixed by "key" in manifest.json
HOST="$(cd "$(dirname "$0")" && pwd)/bamboo_config_host.py"
DIRS=(
    "$HOME/.config/microsoft-edge/NativeMessagingHosts"
    "$HOME/.config/google-chrome/NativeMessagingHosts"
    "$HOME/.config/chromium/NativeMessagingHosts"
)

for dir in "${DIRS[@]}"; do
    if [[ "${1:-}" == "--remove" ]]; then
        rm -f "$dir/$NAME.json" && echo "removed $dir/$NAME.json"
        continue
    fi
    [[ -d "$(dirname "$dir")" ]] || continue   # browser not installed
    mkdir -p "$dir"
    cat > "$dir/$NAME.json" <<JSON
{
  "name": "$NAME",
  "description": "Bamboo input modes for the Bamboo Tab Tag extension",
  "path": "$HOST",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$EXT_ID/"]
}
JSON
    echo "installed $dir/$NAME.json"
done
