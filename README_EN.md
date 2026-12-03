IBus Bamboo (fork)
==================

A Vietnamese input method for Linux. This is a fork of [BambooEngine/ibus-bamboo](https://github.com/BambooEngine/ibus-bamboo) (v0.8.5).

This fork sends text to applications **one character at a time**. That fixes these bugs:

- **Zed** (X11): letters go missing after a tone mark, e.g. `tieengs` becomes `tiếg`.
- **Web terminals in Edge/Chrome**: text disappears after a tone mark, e.g. `ps ãu` followed by `x` becomes `ps `.

[Tiếng Việt](README.md)

## Contents

- [Installation](#installation)
  - [First install](#first-install)
  - [Updating](#updating)
  - [Rolling back](#rolling-back)
- [Usage](#usage)
  - [Turning Vietnamese on and off](#turning-vietnamese-on-and-off)
  - [Per-application input modes](#per-application-input-modes)
  - [Notes](#notes)

## Installation

Tested on Ubuntu 22.04 with GNOME in an **Xorg (X11)** session.

### First install

**1. Install the dependencies**

```sh
sudo apt install ibus git golang-go gcc libx11-dev libxtst-dev libgtk-3-dev
```

**2. Get the source code**

```sh
git clone git@github.com:irisvn/ibus-bamboo.git ~/Dev/ibus-bamboo
```

**3. Build and install**

Run this in a regular terminal, because it asks for your `sudo` password:

```sh
cd ~/Dev/ibus-bamboo && scripts/local-install.sh
```

The script runs the tests, builds the engine, installs it into `/usr` and restarts IBus. If bamboo isn't installed yet, it also installs the icons and the IBus component file.

**4. Add Bamboo to your input sources** (you only need to do this once)

Go to **Settings → Keyboard → Input Sources → +** and choose **Vietnamese → Vietnamese (Bamboo)**.

Or run:

```sh
gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'us'), ('ibus', 'Bamboo')]"
```

**5. Restart any running applications** (Zed, browsers, and so on) so they reconnect to IBus.

### Updating

After you change the code or pull new commits, run the install script again:

```sh
cd ~/Dev/ibus-bamboo
git pull
scripts/local-install.sh
```

- Before replacing anything, the script backs up the current engine as `/usr/lib/ibus-bamboo/ibus-engine-bamboo.bak-<timestamp>`.
- If the new build is identical to the installed engine, the script does nothing.
- To run the tests and build without installing: `scripts/local-install.sh --build`.

To pull in new changes from the original project:

```sh
git remote add upstream https://github.com/BambooEngine/ibus-bamboo.git   # first time only
git fetch upstream
git merge upstream/master
scripts/local-install.sh
```

### Rolling back

After each install, the script prints the matching rollback command. It looks like this:

```sh
sudo install -m755 /usr/lib/ibus-bamboo/ibus-engine-bamboo.bak-<timestamp> /usr/lib/ibus-bamboo/ibus-engine-bamboo
systemctl --user restart org.freedesktop.IBus.session.GNOME.service
```

## Usage

### Turning Vietnamese on and off

- To switch between English and Bamboo, press <kbd>Super</kbd>+<kbd>Space</kbd> (GNOME's input source shortcut).
- The default typing method is **Telex**. You can switch to VNI, VIQR and others from the Bamboo menu in the GNOME top bar.

### Per-application input modes

Each application keeps its own **input mode**. An *input mode* is different from a *typing method* (Telex, VNI, and so on).

To change the input mode, click a text field in the application, press <kbd>Shift</kbd>+<kbd>~</kbd>, then press the matching number:

| No. | Mode | Notes |
|---|---|---|
| 1 | Pre-edit | Underlines text while you type; the most reliable mode |
| 2 | Surrounding Text | No underline; the application must support it |
| 3 | ForwardKeyEvent I | No underline; works with most applications |
| 4 | ForwardKeyEvent II | No underline; corrects text with Shift+Left |
| 5 | Forward as commit | No underline; **don't use it in Edge/Chrome**, which get the wrong characters |
| 6 | XTestFakeKeyEvent | No underline; simulates key presses at the X11 level |
| 7 | Exclude | Turns off Vietnamese input for this application |

Recommended modes:

| Application | Mode |
|---|---|
| Zed | 3 |
| Edge / Chrome (including web terminals) | 3 |
| VS Code, JetBrains IDEs, terminals | 3 |
| Other applications | 3, or 1 if you run into problems |

### Notes

- To type `~`, press <kbd>Shift</kbd>+<kbd>~</kbd> twice.
- **Don't use `ibus restart`.** On Ubuntu 22.04 it stops IBus without starting it again. To restart IBus, use:
  ```sh
  systemctl --user restart org.freedesktop.IBus.session.GNOME.service
  ```
- Prefer an **Xorg** session. IBus support for Wayland is still limited.
- Reinstalling `ibus-bamboo` from the PPA or apt overwrites this fork's engine. If that happens, run `scripts/local-install.sh` again.

## License

GNU General Public License v3.0, the same as the original project.
