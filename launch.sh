#!/usr/bin/env bash
# Khởi động lại polybar (bar "main"). i3 gọi script này qua exec_always.

LOG="${XDG_CACHE_HOME:-$HOME/.cache}/polybar-main.log"
mkdir -p "$(dirname "$LOG")"

# tắt bản đang chạy rồi đợi nó thoát hẳn
pkill -x polybar 2>/dev/null
while pgrep -u "$(id -u)" -x polybar >/dev/null 2>&1; do
  sleep 0.2
done

echo "---- $(date '+%F %T') ----" >>"$LOG"
nohup polybar main >>"$LOG" 2>&1 &
disown
