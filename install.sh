#!/usr/bin/env bash
#
# mybarcf - cài polybar cho i3wm chỉ bằng một lệnh:
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/vinhdubaii/mybarcf/main/install.sh)
#
# Script sẽ:
#   1. cài polybar, pavucontrol, (nếu chưa có)
#   2. cài font icon "Symbols Nerd Font" vào ~/.local/share/fonts
#   3. GHI ĐÈ ~/.config/polybar/config.ini (bản cũ được backup lại)
#   4. tắt khối `bar { ... }` (i3bar) trong config i3 (có backup) và thêm
#      exec_always để i3 tự chạy polybar
#
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/vinhdubaii/mybarcf/main"
FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.zip"

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/polybar"
FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
STAMP="$(date +%Y%m%d-%H%M%S)"

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m xx\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Đừng chạy bằng root. Script sẽ tự gọi sudo khi cần cài gói."

# Thư mục chứa script (rỗng nếu chạy qua <(curl ...) hoặc | bash)
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ---------------------------------------------------------------------------
# 1. Gói phần mềm
# ---------------------------------------------------------------------------
install_packages() {
  local missing=0 c
  for c in polybar pavucontrol curl unzip fc-cache; do
    command -v "$c" >/dev/null 2>&1 || missing=1
  done
  if [ "$missing" -eq 0 ]; then
    say "Các gói cần thiết đã có sẵn."
    return 0
  fi

  command -v sudo >/dev/null 2>&1 || die "Thiếu gói và không có sudo. Hãy cài tay: polybar pavucontrol curl unzip fontconfig"

  say "Cài gói: polybar pavucontrol curl unzip fontconfig"
  if command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm polybar pavucontrol curl unzip fontconfig
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y polybar pavucontrol curl unzip fontconfig
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y polybar pavucontrol curl unzip fontconfig
  elif command -v zypper >/dev/null 2>&1; then
    sudo zypper --non-interactive install polybar pavucontrol curl unzip fontconfig
  elif command -v xbps-install >/dev/null 2>&1; then
    sudo xbps-install -Sy polybar pavucontrol curl unzip fontconfig
  elif command -v apk >/dev/null 2>&1; then
    sudo apk add polybar pavucontrol curl unzip fontconfig
  else
    die "Không nhận ra trình quản lý gói. Hãy cài tay: polybar pavucontrol curl unzip fontconfig"
  fi
}

# ---------------------------------------------------------------------------
# 2. Font icon
# ---------------------------------------------------------------------------
# Không dùng `grep -q` ở đây: nó thoát sớm làm fc-list bị SIGPIPE,
# và với `set -o pipefail` cả pipeline sẽ báo lỗi dù font có thật.
has_font() {
  fc-list 2>/dev/null | grep -i "Symbols Nerd Font" >/dev/null
}

install_font() {
  if has_font; then
    say "Font Symbols Nerd Font đã có."
    return 0
  fi

  say "Tải font Symbols Nerd Font..."
  curl -fsSL "$FONT_URL" -o "$TMP/font.zip" || die "Không tải được font: $FONT_URL"
  mkdir -p "$FONT_DIR/SymbolsNerdFont"
  unzip -oq "$TMP/font.zip" '*.ttf' -d "$FONT_DIR/SymbolsNerdFont"
  fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true

  has_font \
    || warn "Đã chép font nhưng fc-list chưa thấy, icon có thể không hiện. Thử đăng xuất/đăng nhập lại."
}

# ---------------------------------------------------------------------------
# 3. Config polybar
# ---------------------------------------------------------------------------
fetch() {  # fetch <tên file trong repo> <đích>
  local name="$1" dest="$2"
  if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/$name" ]; then
    cp "$SRC_DIR/$name" "$dest"
  else
    curl -fsSL "$REPO_RAW/$name" -o "$dest" || die "Không tải được $REPO_RAW/$name"
  fi
  [ -s "$dest" ] || die "File $name rỗng."
}

polybar_is_old() {  # true nếu polybar < 3.7 (chưa có module internal/tray)
  local v
  v="$(polybar --version 2>/dev/null | sed -n '1s/[^0-9]*\([0-9][0-9.]*\).*/\1/p')"
  [ -n "$v" ] || return 1
  [ "$(printf '%s\n%s\n' "$v" 3.7 | sort -V | head -n1)" != "3.7" ]
}

install_config() {
  mkdir -p "$CONF_DIR"
  fetch config.ini "$TMP/config.ini"
  fetch launch.sh  "$TMP/launch.sh"

  if polybar_is_old; then
    warn "polybar < 3.7: dùng tray kiểu cũ (tray-position = right)."
    awk '
      /^\[module\/tray\]/ { skip = 1; next }
      skip && /^\[/       { skip = 0 }
      skip                { next }
      /^modules-right/    { sub(/ tray /, " ") }
      { print }
      /^enable-ipc/       { print "tray-position = right"; print "tray-padding = 6" }
    ' "$TMP/config.ini" >"$TMP/config.ini.new"
    mv "$TMP/config.ini.new" "$TMP/config.ini"
  fi

  if [ -f "$CONF_DIR/config.ini" ]; then
    cp -a "$CONF_DIR/config.ini" "$CONF_DIR/config.ini.bak-$STAMP"
    say "Đã backup config cũ: $CONF_DIR/config.ini.bak-$STAMP"
  fi

  cp "$TMP/config.ini" "$CONF_DIR/config.ini"
  cp "$TMP/launch.sh"  "$CONF_DIR/launch.sh"
  chmod +x "$CONF_DIR/launch.sh"
  say "Đã ghi $CONF_DIR/config.ini"
}

# ---------------------------------------------------------------------------
# 4. i3: tắt i3bar, tự chạy polybar
# ---------------------------------------------------------------------------
patch_i3() {
  local cfg="" f
  for f in "${XDG_CONFIG_HOME:-$HOME/.config}/i3/config" "$HOME/.i3/config"; do
    if [ -f "$f" ]; then cfg="$f"; break; fi
  done

  if [ -z "$cfg" ]; then
    warn "Không thấy file config i3. Tự thêm dòng này vào config i3 của bạn:"
    warn "  exec_always --no-startup-id $CONF_DIR/launch.sh"
    return 0
  fi

  cp -a "$cfg" "$cfg.bak-$STAMP"
  say "Đã backup config i3: $cfg.bak-$STAMP"

  # Comment out các khối `bar { ... }` (kể cả khối lồng nhau như colors { ... })
  awk '
    !inbar && /^[ \t]*bar[ \t]*\{/ { inbar = 1; depth = 0 }
    inbar {
      if ($0 !~ /^[ \t]*#/) {
        line = $0
        depth += gsub(/\{/, "{", line)
        depth -= gsub(/\}/, "}", line)
      }
      print "# [mybarcf] " $0
      if (depth <= 0) { inbar = 0 }
      next
    }
    { print }
  ' "$cfg" >"$TMP/i3config"
  cat "$TMP/i3config" >"$cfg"

  if ! grep -qF "polybar/launch.sh" "$cfg"; then
    {
      printf '\n# [mybarcf] chạy polybar\n'
      printf 'exec_always --no-startup-id %s\n' "$CONF_DIR/launch.sh"
    } >>"$cfg"
  fi
  say "Đã cập nhật config i3: $cfg"
}

apply_now() {
  if command -v i3-msg >/dev/null 2>&1 && pgrep -x i3 >/dev/null 2>&1; then
    say "Reload i3..."
    i3-msg reload >/dev/null || warn "i3-msg reload lỗi, hãy bấm Mod+Shift+C."
  elif [ -n "${DISPLAY:-}" ]; then
    say "Chạy polybar..."
    setsid "$CONF_DIR/launch.sh" >/dev/null 2>&1 &
  else
    say "Không thấy phiên X đang chạy: polybar sẽ lên ở lần đăng nhập i3 tới."
  fi
}

install_packages
install_font
install_config
patch_i3
apply_now

cat <<EOF

Xong. Backup (nếu có) nằm cạnh file gốc với đuôi .bak-$STAMP
  - Khôi phục polybar: cp $CONF_DIR/config.ini.bak-$STAMP $CONF_DIR/config.ini
  - Log của polybar:   ${XDG_CACHE_HOME:-$HOME/.cache}/polybar-main.log
EOF
