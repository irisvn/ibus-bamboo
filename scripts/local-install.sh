#!/usr/bin/env bash
# Build ibus-bamboo from this checkout and install the engine binary locally.
#
#   scripts/local-install.sh          # test + build + install + restart ibus
#                                     # (full install if bamboo is not installed yet)
#   scripts/local-install.sh --build  # test + build only (no sudo)
#
# Needs a real terminal (sudo asks for a password).
set -euo pipefail

cd "$(dirname "$0")/.."

TARGET=/usr/lib/ibus-bamboo/ibus-engine-bamboo
OUT=build/ibus-engine-bamboo
VERSION="$(sed -n 's/^version="\(.*\)"/\1/p' scripts/build)-local-$(git rev-parse --short HEAD)"

# Linuxbrew's binutils breaks cgo linking against system X11/GTK libs,
# so build with the system toolchain and only borrow the go binary.
GO_BIN="$(command -v go)"
export PATH="/usr/bin:/bin:$(dirname "$(readlink -f "$GO_BIN")")"
export CC=/usr/bin/gcc CGO_ENABLED=1

echo ">> go test"
go test -mod=vendor .

echo ">> go build ($VERSION)"
mkdir -p build
go build -mod=vendor -ldflags "-w -s -X main.Version=${VERSION}" -o "$OUT" .
echo "   built $OUT"

[[ "${1:-}" == "--build" ]] && exit 0

if [[ ! -e "$TARGET" ]]; then
    # Fresh machine: install engine + icons + data + ibus component file.
    echo ">> bamboo not installed yet, doing a full install into /usr"
    cp -f "$OUT" ./ibus-engine-bamboo   # scripts/install expects it here
    sudo sh scripts/install /usr ""
    rm -f ./ibus-engine-bamboo
    BACKUP=""
elif cmp -s "$OUT" "$TARGET"; then
    echo ">> installed binary is already identical, nothing to do"
    exit 0
else
    BACKUP="${TARGET}.bak-$(date +%Y%m%d-%H%M%S)"
    echo ">> backup $TARGET -> $BACKUP"
    sudo cp -p "$TARGET" "$BACKUP"
    echo ">> install $OUT -> $TARGET"
    sudo install -m755 "$OUT" "$TARGET"
fi

# Do NOT use `ibus restart` here: on Ubuntu 22.04 GNOME it stops the
# systemd-managed daemon without starting it again.
echo ">> restart ibus"
systemctl --user restart org.freedesktop.IBus.session.GNOME.service

echo "Done. Restart Zed (and other XIM apps) so they reconnect to ibus."
[[ -n "$BACKUP" ]] && echo "Rollback: sudo install -m755 $BACKUP $TARGET && systemctl --user restart org.freedesktop.IBus.session.GNOME.service"
