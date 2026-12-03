IBus Bamboo (bản fork)
======================

Bộ gõ tiếng Việt cho Linux, fork từ [BambooEngine/ibus-bamboo](https://github.com/BambooEngine/ibus-bamboo) (v0.8.5).

[English](README_EN.md)

Bản fork này gửi chữ cho ứng dụng **từng ký tự một**, nhờ vậy sửa được các lỗi:

- **Zed** (X11): rơi chữ khi bỏ dấu, ví dụ `tieengs` ra `tiếg`.
- **Web terminal trên Edge/Chrome**: mất chữ sau khi bỏ dấu, ví dụ `ps ãu` gõ thêm `x` thì ra `ps `.

## Mục lục

- [Cài đặt](#cài-đặt)
  - [Cài lần đầu](#cài-lần-đầu)
  - [Cập nhật](#cập-nhật)
  - [Quay lại bản cũ](#quay-lại-bản-cũ)
- [Sử dụng](#sử-dụng)
  - [Bật/tắt tiếng Việt](#bậttắt-tiếng-việt)
  - [Chế độ gõ cho từng ứng dụng](#chế-độ-gõ-cho-từng-ứng-dụng)
  - [Lưu ý](#lưu-ý)

## Cài đặt

Đã kiểm tra trên Ubuntu 22.04, GNOME, phiên **Xorg (X11)**.

### Cài lần đầu

**1. Cài các gói cần thiết**

```sh
sudo apt install ibus git golang-go gcc libx11-dev libxtst-dev libgtk-3-dev
```

**2. Tải mã nguồn**

```sh
git clone git@github.com:irisvn/ibus-bamboo.git ~/Dev/ibus-bamboo
```

**3. Build và cài đặt**

Chạy lệnh dưới trong một terminal thông thường, vì lệnh sẽ hỏi mật khẩu `sudo`:

```sh
cd ~/Dev/ibus-bamboo && scripts/local-install.sh
```

Script sẽ lần lượt chạy test, build, cài vào `/usr`, rồi khởi động lại IBus. Nếu máy chưa có bamboo, script tự cài đầy đủ engine, icon và file khai báo cho IBus.

**4. Thêm Bamboo vào danh sách bộ gõ** (chỉ cần làm một lần)

Vào **Settings → Keyboard → Input Sources → +**, chọn **Vietnamese → Vietnamese (Bamboo)**.

Hoặc chạy lệnh:

```sh
gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'us'), ('ibus', 'Bamboo')]"
```

**5. Mở lại các ứng dụng đang chạy** (Zed, trình duyệt…) để chúng kết nối lại với IBus.

### Cập nhật

Sau khi sửa code hoặc kéo bản mới về, chạy lại đúng lệnh cài đặt:

```sh
cd ~/Dev/ibus-bamboo
git pull
scripts/local-install.sh
```

- Trước khi ghi đè, script tự sao lưu bản đang dùng thành `/usr/lib/ibus-bamboo/ibus-engine-bamboo.bak-<thời gian>`.
- Nếu bản build ra giống hệt bản đang cài, script bỏ qua, không làm gì.
- Chỉ muốn chạy test và build, không cài: `scripts/local-install.sh --build`.

Muốn lấy thêm thay đổi mới từ dự án gốc:

```sh
git remote add upstream https://github.com/BambooEngine/ibus-bamboo.git   # chỉ chạy lần đầu
git fetch upstream
git merge upstream/master
scripts/local-install.sh
```

### Quay lại bản cũ

Sau mỗi lần cài, script in ra lệnh rollback tương ứng. Lệnh có dạng:

```sh
sudo install -m755 /usr/lib/ibus-bamboo/ibus-engine-bamboo.bak-<thời gian> /usr/lib/ibus-bamboo/ibus-engine-bamboo
systemctl --user restart org.freedesktop.IBus.session.GNOME.service
```

## Sử dụng

### Bật/tắt tiếng Việt

- Chuyển giữa tiếng Anh và Bamboo: <kbd>Super</kbd>+<kbd>Space</kbd>, theo phím tắt chuyển bộ gõ của GNOME.
- Kiểu gõ mặc định là **Telex**. Có thể đổi sang VNI, VIQR… trong menu Bamboo trên thanh trạng thái của GNOME.

### Chế độ gõ cho từng ứng dụng

Mỗi ứng dụng được lưu một **chế độ gõ** riêng. Đừng nhầm *chế độ gõ* với *kiểu gõ* (Telex, VNI…).

Để đổi chế độ gõ: bấm vào ô nhập chữ của ứng dụng, nhấn <kbd>Shift</kbd>+<kbd>~</kbd>, rồi bấm phím số tương ứng:

| Số | Chế độ | Ghi chú |
|---|---|---|
| 1 | Pre-edit | Có gạch chân khi đang gõ, ổn định nhất |
| 2 | Surrounding Text | Không gạch chân, cần ứng dụng hỗ trợ |
| 3 | ForwardKeyEvent I | Không gạch chân, dùng được với hầu hết ứng dụng |
| 4 | ForwardKeyEvent II | Không gạch chân, sửa bằng Shift+Left |
| 5 | Forward as commit | Không gạch chân, **không dùng cho Edge/Chrome** (ra ký tự sai) |
| 6 | XTestFakeKeyEvent | Không gạch chân, giả lập phím ở mức X11 |
| 7 | Loại trừ | Không gõ tiếng Việt trong ứng dụng này |

Chế độ khuyên dùng:

| Ứng dụng | Chế độ |
|---|---|
| Zed | 3 |
| Edge / Chrome (kể cả web terminal) | 3 |
| VS Code, JetBrains, terminal | 3 |
| Ứng dụng khác | 3; nếu bị lỗi thì thử 1 |

### Lưu ý

- Để gõ ký tự `~`, nhấn <kbd>Shift</kbd>+<kbd>~</kbd> hai lần.
- **Không dùng `ibus restart`**: trên Ubuntu 22.04, lệnh này tắt IBus mà không bật lại. Muốn khởi động lại IBus, dùng:
  ```sh
  systemctl --user restart org.freedesktop.IBus.session.GNOME.service
  ```
- Nên dùng phiên **Xorg**. IBus hỗ trợ Wayland chưa tốt.
- Nếu cài lại `ibus-bamboo` từ PPA hoặc apt, bản sửa sẽ bị ghi đè. Khi đó chạy lại `scripts/local-install.sh`.

## Giấy phép

GNU General Public License v3.0, giống dự án gốc.
