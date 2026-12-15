#!/usr/bin/env bash
# Build and install IBus Bamboo with its GTK control panel and V/E tray icon.
# Same steps on every desktop (Ubuntu GNOME, Linux Mint Cinnamon, ...).
#
#   ./install.sh              install or update (asks for the sudo password)
#   ./install.sh --build      run the tests and build only, no sudo
#   ./install.sh --uninstall  remove everything this script installed
#
# Run it from a normal terminal inside your desktop session.
set -euo pipefail
cd "$(dirname "$0")"

PREFIX=/usr
LIB=$PREFIX/lib/ibus-bamboo
SHARE=$PREFIX/share/ibus-bamboo
BIN=$PREFIX/bin
COMPONENT=$PREFIX/share/ibus/component/bamboo.xml
APP=$PREFIX/share/applications/ibus-setup-Bamboo.desktop
AUTOSTART=/etc/xdg/autostart
TARGET=$LIB/ibus-engine-bamboo
OUT=build/ibus-engine-bamboo
GNOME_IBUS=org.freedesktop.IBus.session.GNOME.service
DEPS=(ibus ibus-gtk3 git make gcc libx11-dev libxtst-dev libgtk-3-dev
      python3-gi gir1.2-gtk-3.0 gir1.2-ibus-1.0)
# Tray backends: XApp (Cinnamon, MATE, Xfce), AppIndicator (GNOME).
XAPP=gir1.2-xapp-1.0
INDICATOR=gir1.2-ayatanaappindicator3-0.1

say() { printf '>> %s\n' "$*"; }
die() { printf '!! %s\n' "$*" >&2; exit 1; }
is_gnome() { [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; }
ibus_running() { pgrep -u "$(id -u)" -x ibus-daemon >/dev/null; }
installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }

have_go() {  # a go at least as new as go.mod asks for, e.g. from Linuxbrew
    local need have
    command -v go >/dev/null || return 1
    need=$(sed -n 's/^go \([0-9.]*\).*/\1/p' go.mod)
    have=$(go version | sed -n 's/.* go\([0-9.]*\).*/\1/p')
    [[ -n $have ]] && [[ $(printf '%s\n%s\n' "$need" "$have" | sort -V | head -1) == "$need" ]]
}

install_deps() {
    # The tray backend bamboo-tray tries first on this desktop, then the other one.
    local tray=("$XAPP" "$INDICATOR")
    is_gnome && tray=("$INDICATOR" "$XAPP")
    if ! command -v apt-get >/dev/null; then
        say "Không phải hệ apt. Hãy tự cài tương đương: ${DEPS[*]} golang-go ${tray[0]}"
        return
    fi
    local missing=() p
    for p in "${DEPS[@]}"; do installed "$p" || missing+=("$p"); done
    have_go || missing+=(golang-go)
    installed "${tray[0]}" && tray=()
    ((${#missing[@]} + ${#tray[@]})) || return 0
    say "Cài các gói còn thiếu: ${missing[*]} ${tray[*]:0:1}"
    sudo apt-get update -qq
    ((${#missing[@]} == 0)) || sudo apt-get install -y "${missing[@]}"
    ((${#tray[@]})) || return 0
    # Without recommends: on Ubuntu, XApp recommends pull in ruby, inxi, lm-sensors...
    sudo apt-get install -y --no-install-recommends "${tray[0]}" && return
    installed "${tray[1]}" && return
    say "Không cài được ${tray[0]}, thử ${tray[1]}"
    sudo apt-get install -y --no-install-recommends "${tray[1]}" ||
        say "Không cài được gói biểu tượng khay (${tray[*]}). Bộ gõ vẫn dùng được, chỉ thiếu biểu tượng V/E."
}

build() {
    # Linuxbrew's binutils breaks cgo linking against system X11/GTK libs,
    # so build with the system toolchain and only borrow the go binary.
    # Call that go by its full path: with /usr/bin first in PATH, a plain `go`
    # could be an older apt golang-go instead of the one have_go checked.
    local go version
    go="$(command -v go)" || die "Không tìm thấy go."
    go="$(readlink -f "$go")"
    export PATH="/usr/bin:/bin:$(dirname "$go")"
    export CC=/usr/bin/gcc CGO_ENABLED=1
    version="$(sed -n 's/^version="\(.*\)"/\1/p' scripts/build)-local-$(git rev-parse --short HEAD 2>/dev/null || echo src)"
    say "go test"
    "$go" test -mod=vendor .
    say "go build ($version)"
    mkdir -p build
    "$go" build -mod=vendor -ldflags "-w -s -X main.Version=${version}" -o "$OUT" .
}

restart_ibus() {
    # On GNOME, do NOT use `ibus restart`: on Ubuntu 22.04 it stops the
    # systemd-managed daemon without starting it again.
    if systemctl --user is-active --quiet "$GNOME_IBUS" 2>/dev/null; then
        RESTART="systemctl --user restart $GNOME_IBUS"
    else
        RESTART="ibus restart --type=direct"
    fi
    if ! ibus_running; then
        say "IBus chưa chạy, bỏ qua bước khởi động lại."
        return
    fi
    say "Khởi động lại IBus"
    $RESTART || say "Không khởi động lại được IBus, hãy đăng xuất rồi đăng nhập lại."
    for _ in $(seq 1 20); do ibus engine >/dev/null 2>&1 && return; sleep 0.5; done
}

remove_old_user_install() {
    # Earlier versions installed into ~/.local; IBus would see two Bamboos.
    local l=$HOME/.local f
    [[ -e $l/share/ibus/component/bamboo.xml || -e $l/lib/ibus-bamboo || -e $l/bin/bamboo-panel ]] || return 0
    say "Gỡ bản cài cũ trong ~/.local"
    pkill -u "$(id -u)" -f "$l/bin/bamboo-tray" 2>/dev/null || true
    rm -rf "$l/lib/ibus-bamboo" "$l/share/ibus-bamboo" "$l/share/ibus/component/bamboo.xml" \
           "$l/bin/bamboo-panel" "$l/bin/bamboo-tray" "$l/bin/bamboo-login" \
           "$l/share/applications/ibus-setup-Bamboo.desktop"
    for f in "$HOME/.config/autostart/bamboo-login.desktop" "$HOME/.config/autostart/bamboo-tray.desktop"; do
        if [[ -f $f ]] && grep -q "$l/bin" "$f"; then rm -f "$f"; fi
    done
    ibus write-cache 2>/dev/null || true
}

enable_bamboo() {
    # Add Bamboo to the input methods the desktop cycles through.
    if is_gnome; then
        add_to_list org.gnome.desktop.input-sources sources "('ibus', 'Bamboo')" "('xkb', 'us')"
    else
        add_to_list org.freedesktop.ibus.general preload-engines "'Bamboo'" "'xkb:us::eng'"
    fi
}

add_to_list() {  # add_to_list SCHEMA KEY ITEM FIRST_ITEM_IF_EMPTY
    local current new
    current=$(gsettings get "$1" "$2" 2>/dev/null) || return 0
    new=$(python3 - "$current" "$3" "$4" <<'EOF'
import ast, sys
cur, item, first = sys.argv[1], ast.literal_eval(sys.argv[2]), ast.literal_eval(sys.argv[3])
items = ast.literal_eval(cur.split(' ', 1)[1] if cur.startswith('@') else cur)
if item in items:
    sys.exit(0)
items = (items or [first]) + [item]
print(repr(items))
EOF
)
    [[ -z $new ]] && return 0
    say "Thêm Bamboo vào danh sách bộ gõ ($1 $2)"
    gsettings set "$1" "$2" "$new"
}

write_root() {  # write_root PATH < content
    sudo tee "$1" >/dev/null
}

new_backup_path() {  # never reuse a name, even within the same second
    local base path n=1
    base="$TARGET.bak-$(date +%Y%m%d-%H%M%S)"
    path=$base
    while [[ -e $path ]]; do path="$base-$n"; n=$((n + 1)); done
    echo "$path"
}

newest_backup() {
    compgen -G "$TARGET.bak-*" | sort -V | tail -1 || true
}

install_files() {
    BACKUP=""
    if [[ -e $TARGET ]] && ! cmp -s "$OUT" "$TARGET"; then
        BACKUP=$(new_backup_path)
        say "Sao lưu engine cũ: $BACKUP"
        sudo cp -p "$TARGET" "$BACKUP"
    elif [[ ! -e $TARGET ]]; then
        # Reinstall after --uninstall: offer the engine that was removed.
        BACKUP=$(newest_backup)
        [[ -z $BACKUP ]] || ! cmp -s "$OUT" "$BACKUP" || BACKUP=""
    fi
    say "Cài vào $PREFIX"
    sudo install -d "$LIB" "$SHARE" "$BIN" "$(dirname "$COMPONENT")" "$(dirname "$APP")" "$AUTOSTART"
    sudo install -m755 "$OUT" "$TARGET"
    sudo cp -R -f icons data "$SHARE/"
    sudo install -m644 ui/bamboo-panel.css "$SHARE/"
    sudo install -m755 ui/bamboo-panel.py "$BIN/bamboo-panel"
    sudo install -m755 ui/bamboo-tray.py "$BIN/bamboo-tray"
    sudo install -m755 scripts/bamboo-login "$BIN/bamboo-login"
    sed "s|<setup>[^<]*</setup>|<setup>$BIN/bamboo-panel</setup>|" data/bamboo.xml | write_root "$COMPONENT"
    write_root "$APP" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Bamboo – Bộ gõ tiếng Việt
Comment=Bảng điều khiển bộ gõ Bamboo
Keywords=UniKey;Telex;VNI;IBus;Vietnamese;
Exec=$BIN/bamboo-panel
Icon=$SHARE/icons/bamboo-panel.svg
Terminal=false
Categories=Settings;
DESKTOP
    write_root "$AUTOSTART/bamboo-tray.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Bamboo – Biểu tượng Việt / Anh
Exec=$BIN/bamboo-tray
Icon=$SHARE/icons/bamboo-panel.svg
X-GNOME-Autostart-Delay=5
Terminal=false
DESKTOP
    # GNOME picks the input source itself (Settings → Input Sources).
    write_root "$AUTOSTART/bamboo-login.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Bamboo – Bật tiếng Việt khi đăng nhập
Exec=$BIN/bamboo-login
NotShowIn=GNOME;
X-GNOME-Autostart-Delay=3
Terminal=false
DESKTOP
}

start_tray() {
    [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]] || return 0
    pgrep -u "$(id -u)" -f "python3 .*bin/bamboo-tray" >/dev/null && pkill -u "$(id -u)" -f "python3 .*bin/bamboo-tray"
    setsid -f "$BIN/bamboo-tray" </dev/null >/dev/null 2>&1 || true
}

uninstall() {
    say "Gỡ IBus Bamboo khỏi $PREFIX"
    pkill -u "$(id -u)" -f "python3 .*bin/bamboo-tray" 2>/dev/null || true
    # Keep the engine backups, plus the engine being removed, so the next
    # ./install.sh can still print a rollback command.
    if [[ -e $TARGET ]]; then
        local last; last=$(newest_backup)
        if [[ -n $last ]] && cmp -s "$TARGET" "$last"; then
            sudo rm -f "$TARGET"
        else
            sudo mv "$TARGET" "$(new_backup_path)"
        fi
    fi
    sudo rm -rf "$SHARE" "$COMPONENT" "$APP" \
                "$BIN/bamboo-panel" "$BIN/bamboo-tray" "$BIN/bamboo-login" \
                "$AUTOSTART/bamboo-tray.desktop" "$AUTOSTART/bamboo-login.desktop"
    rm -f "$HOME/.config/autostart/bamboo-tray.desktop" "$HOME/.config/autostart/bamboo-login.desktop"
    remove_old_user_install
    restart_ibus
    if [[ -n $(newest_backup) ]]; then
        say "Giữ lại bản sao lưu engine trong $LIB. Xoá hẳn: sudo rm -rf $LIB"
    else
        sudo rm -rf "$LIB"
    fi
    say "Đã gỡ. Cấu hình trong ~/.config/ibus-bamboo được giữ lại."
}

case "${1:-}" in
    --build) build; exit 0 ;;
    --uninstall) uninstall; exit 0 ;;
    "") ;;
    *) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac

[[ $(id -u) != 0 ]] || die "Chạy bằng tài khoản thường, không dùng sudo. Script sẽ tự hỏi mật khẩu khi cần."
if command -v dpkg-query >/dev/null && installed ibus-bamboo; then
    die "Đang có gói ibus-bamboo từ apt/PPA. Gỡ trước: sudo apt remove ibus-bamboo"
fi

install_deps
build
remove_old_user_install
install_files
if ! ibus_running && ! is_gnome && command -v im-config >/dev/null; then
    say "Chọn IBus làm bộ gõ của hệ thống (im-config -n ibus)"
    im-config -n ibus || true
    NEED_RELOGIN=1
fi
restart_ibus
enable_bamboo
start_tray

echo
say "Xong. Mở 'Bamboo – Bộ gõ tiếng Việt' trong menu ứng dụng để chỉnh thiết lập."
[[ -z ${NEED_RELOGIN:-} ]] || say "Hãy đăng xuất rồi đăng nhập lại để IBus khởi động."
say "Mở lại các ứng dụng đang chạy (Zed, trình duyệt...) để chúng kết nối lại với IBus."
if [[ -n $BACKUP ]]; then
    say "Quay lại bản cũ: sudo install -m755 $BACKUP $TARGET && $RESTART"
fi
