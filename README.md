# mybarcf

Polybar tối giản cho **i3wm**, có icon (Nerd Font).

- **Trái:** workspace i3 (mặc định của i3, chỉ hiện workspace đang tồn tại)
- **Giữa:** ngày giờ
- **Phải:** volume · RAM · CPU · system tray · menu nguồn (Logout / Suspend / Reboot / Shutdown)

## Cài đặt (một lệnh)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/vinhdubaii/mybarcf/main/install.sh)
```

Script sẽ:

1. Cài `polybar`, `pavucontrol` bằng trình quản lý gói của distro (pacman, apt, dnf, zypper, xbps, apk).
2. Cài font **Symbols Nerd Font** vào `~/.local/share/fonts`.
3. **Ghi đè** `~/.config/polybar/config.ini` (bản cũ được backup thành `config.ini.bak-<thời gian>`).
4. Comment out khối `bar { ... }` (i3bar) trong config i3 và thêm
   `exec_always --no-startup-id ~/.config/polybar/launch.sh` (cũng có backup).
5. Reload i3 để bar lên ngay.

Hoặc clone về rồi chạy:

```bash
git clone https://github.com/vinhdubaii/mybarcf.git && ./mybarcf/install.sh
```

> Repo phải để **Public** thì lệnh `curl` ở trên mới tải được file.

## Dùng

| Module | Thao tác |
|---|---|
| Volume | click trái: tắt/bật tiếng · cuộn: tăng/giảm · click phải: mở `pavucontrol` |
| Power | click icon nguồn để bung menu sang trái, click `✕` để thu lại |

**Lưu ý:** Reboot và Shutdown chạy ngay khi bấm, không hỏi xác nhận.

## Tùy chỉnh nhanh

Sửa `~/.config/polybar/config.ini`, rồi chạy `~/.config/polybar/launch.sh` để nạp lại.

- Thêm/bớt nút nguồn: các dòng `menu-0-N` và `menu-0-N-exec` ở cuối file (đánh số liên tục từ 0).
- Logout (`i3-msg exit`) sẽ đưa bạn về màn hình đăng nhập SDDM.
- Đổi màu: mục `[colors]` ở đầu file.
- Đổi cỡ icon: `font-1 = "Symbols Nerd Font:size=12;3"`.

Polybar < 3.7 chưa có module `internal/tray`; `install.sh` tự chuyển sang kiểu tray cũ (`tray-position = right`), khi đó tray nằm sát mép phải và menu nguồn đứng bên trái tray.

## Gỡ / khôi phục

```bash
cp ~/.config/polybar/config.ini.bak-<thời gian> ~/.config/polybar/config.ini
cp ~/.config/i3/config.bak-<thời gian> ~/.config/i3/config
i3-msg reload
```

## Gỡ lỗi

```bash
polybar main            # chạy thẳng trong terminal để xem lỗi
cat ~/.cache/polybar-main.log
fc-list | grep -i "Symbols Nerd"   # kiểm tra font icon
```
