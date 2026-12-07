<p align="center">
  <img src="linux/res/icons/128.png" width="128" height="128" alt="PTZ Control icon: a green crosshair over a grid, like an old phosphor screen, on a dark rounded square">
</p>

<h1 align="center">PTZ Control</h1>

<p align="center">
  <b>Reads and sets pan, tilt and zoom on PTZ cameras, on macOS, Linux and Windows.</b><br>
  ONVIF cameras (Bosch, Milesight and others) and Axis cameras, reached directly or through an SSH host.<br>
  Aim on the camera's own picture, type exact positions, and connect without moving the camera.
</p>

<p align="center">
  <img alt="C++20 core" src="https://img.shields.io/badge/core-C%2B%2B20-00599c?style=flat-square&logo=cplusplus">
  <img alt="macOS · Linux · Windows" src="https://img.shields.io/badge/macOS%20%C2%B7%20Linux%20%C2%B7%20Windows-1f6feb?style=flat-square">
  <a href="https://github.com/dunkelherzmann/ptz-control/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/dunkelherzmann/ptz-control?style=flat-square&label=release&color=3a3a3a"></a>
  <a href="https://github.com/dunkelherzmann/ptz-control/actions/workflows/build.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/dunkelherzmann/ptz-control/build.yml?branch=main&style=flat-square&label=build"></a>
  <img alt="MIT licence" src="https://img.shields.io/badge/licence-MIT-3a3a3a?style=flat-square">
</p>

<p align="center">
  <a href="https://github.com/dunkelherzmann/ptz-control/releases/latest"><img alt="Get the latest release" src="https://img.shields.io/badge/Get%20the%20latest%20release-1f6feb?style=for-the-badge&logo=github&logoColor=white" height="40"></a>
  <br>
  <sub>Release 1.0.81 (Mac only) is older than the app pictured below; build from source for the newest.</sub>
</p>

<p align="center">
  <a href="#downloads"><b>Download PTZ Control</b></a> ·
  <a href="https://github.com/dunkelherzmann/ptz-control/releases">Releases</a> ·
  <a href="SPECIFICATION.md">Specification</a> ·
  <a href="#herbs-apps">Herb's apps</a>
</p>

<br>

<p align="center">
  <img src="docs/readme/window.png" alt="PTZ Control's window on a Mac, connected to an Axis test camera with its view measured: the Connection panel on the left; on the right the camera's picture with the pan and tilt lines drawn over it at its own scale, the current position, travel meters for pan, tilt and zoom, the target fields and the log" width="100%">
  <br>
  <sub>An Axis test camera with its view measured: pan and tilt lines over its picture, the position and the meters.</sub>
</p>

<p align="center">
  <a href="#how-it-works">How it works</a> ·
  <a href="#features">Features</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="#downloads">Downloads</a> ·
  <a href="#build-from-source">Build</a> ·
  <a href="#status">Status</a>
</p>

<br>

<table>
  <tr>
    <td width="25%" valign="top">
      <h3>🎯&nbsp;&nbsp;Aim on the picture</h3>
      Click a point of the camera's picture to aim there, double-click to move: the plane is drawn at the picture's own scale.
    </td>
    <td width="25%" valign="top">
      <h3>📷&nbsp;&nbsp;ONVIF and Axis</h3>
      Bosch, Milesight and other ONVIF cameras, and Axis cameras through VAPIX, with their live video or still pictures.
    </td>
    <td width="25%" valign="top">
      <h3>🔗&nbsp;&nbsp;Through SSH</h3>
      Reach a camera on another network through an SSH host, with your own keys, config and agent.
    </td>
    <td width="25%" valign="top">
      <h3>🔐&nbsp;&nbsp;Saved logins</h3>
      SSH and camera logins kept encrypted under an Administrator Password, never in the system keychain.
    </td>
  </tr>
</table>

<br>

## How it works

1. **Route:** choose **Local** (the camera is reachable from this computer) or **SSH Host**.
2. **Camera:** choose **Bosch/Milesight** (ONVIF) or **Axis** (VAPIX) and enter its details.
3. **Connect** (⌘K). Connecting never moves the camera: it reads the position and shows the picture.
4. **Aim and move:** click the picture, drag a travel meter or type pan, tilt and zoom, then **Move** (⌘↩).

## Features

- **Readings in the camera's own digits:** a value the camera didn't report shows as `—` or a hatched meter, never
  as zero. The position refreshes every 2 seconds, read-only, and ⌘P pauses it.
- **Live view:** the camera's H.264 video over RTSP plays under the plane; when it can't, still pictures take over,
  with a new one after every move.
- **Measure View** (⇧⌘M) measures the camera's view at the current zoom, so a click on the picture lands where you
  pointed.
- **Exact targets:** absolute pan, tilt and zoom; leave a field blank (or `x`) to keep that axis.
- **Return to Start** (⌘B) goes back to where the camera was when you connected, and **Stop** (⌘.) halts any move.
- **Camera web page:** ⌘L opens the camera's own web interface, through the SSH route too.
- **Phosphor looks:** System (follows light and dark), Green, Amber, Blue and Mono.
- **Menus in the window:** every command sits under ☰ at the right of the header, with its shortcut.

Non-secret connection settings are remembered. Passwords stay in memory only, unless you tick **Save login**: the
username and password are then saved, in two separate lists for SSH and cameras, encrypted with an Administrator
Password you choose (or, by explicit choice, as plain text). Pick a saved login from the **Login** menu above the SSH
or camera fields, and edit them in ☰ ▸ Camera ▸ Manage Logins (⇧⌘L). A forgotten Administrator Password can't be
recovered. `PTZ_USER` and `PTZ_PASSWORD` are honoured as defaults when set.

### The SSH route

Uses the system `ssh` (no `sshpass`). The Host Password answers the first SSH
password prompt; key passphrases, MFA codes and further prompts appear as
dialogs. Your `~/.ssh/config`, agent and keys work as usual, and an optional
key file can be set. New host keys are accepted on first use. If a host key
*changes*, the app shows the new fingerprint and asks before replacing it
(`ssh-keygen` keeps a `.old` backup).

How each part works is in [SPECIFICATION.md](SPECIFICATION.md).

## Keyboard shortcuts

⌘ on a Mac, Ctrl on Linux and Windows (and Alt for ⌥).

| Keys | Does |
|---|---|
| ⌘K | Connect, or Cancel while connecting |
| ⌘↩ | Move to the target (also Return in a target field, or a double-click on the picture or a meter) |
| ⌘B | Return to Starting Position |
| ⌘. | Stop Motion |
| ⌘R, ⌘P | Refresh the position, pause or resume the 2 s refresh |
| ⇧⌘R | Refresh Picture |
| ⇧⌘M | Measure View |
| ⌘' | Show or hide the grid |
| ⌘L | Open the camera's web interface |
| ⇧⌘L | Manage Logins |
| ⌥⌘1–5 | Phosphor: System, Green, Amber, Blue, Mono |
| ⌘? (F1 on Linux and Windows) | Coordinate Help |

## Downloads

The [Releases](https://github.com/dunkelherzmann/ptz-control/releases/latest) page has the Mac app. It isn't signed by Apple, so macOS asks once before
opening it, as described below. Linux and Windows are [built from source](#build-from-source) for now.

### macOS

For macOS 14 or later (Apple silicon and Intel). Unzip `PTZ-Control-<version>-macOS.zip` and drag **PTZ Control**
to Applications. Because it isn't notarized, macOS refuses to open it at first. Remove the quarantine flag once:

```sh
xattr -dr com.apple.quarantine "/Applications/PTZ Control.app"
```

Or try to open the app once, then click **Open Anyway** in System Settings ▸ Privacy & Security. On macOS 15 and
later, Control-click ▸ Open doesn't get past the warning. Only allow copies downloaded from this repository's Releases.

## Build from source

```sh
git clone https://github.com/dunkelherzmann/ptz-control.git
cd ptz-control
```

### macOS (14 or later)

It needs only the Xcode Command Line Tools (`xcode-select --install`):

```sh
# dist/PTZ Control.app, universal (Apple silicon and Intel)
macos/scripts/build.sh
# also the zip for a release
macos/scripts/build.sh --zip
```

The app is ad-hoc signed. One built on your own Mac isn't quarantined, so it opens without a warning.

### Windows (10 and 11, x64)

Built on Windows with the Visual Studio 2022 C++ Build Tools (the free
"Desktop development with C++" workload) and git, from PowerShell:

```powershell
# builds dist\PTZControl.exe
powershell -ExecutionPolicy Bypass -File windows\scripts\build.ps1
# also dist\PTZ-Control-<version>-Windows-x64.zip
powershell -ExecutionPolicy Bypass -File windows\scripts\build.ps1 -Zip
# vault test, then a private test copy vs. the mock camera
powershell -ExecutionPolicy Bypass -File windows\scripts\test.ps1
```

The result is a single statically linked `PTZControl.exe` (about 0.9 MB) that
imports only Windows system DLLs. Each build is also copied to the desktop as
`PTZ Control.exe`, replacing the older copy. Copy it anywhere and run it: there is no
installer, it runs as the signed-in user (`asInvoker`), and settings live
under `HKCU\Software\PTZControl`. Shortcuts use Ctrl in place of ⌘; the ☰
button holds the menu.

- **Local route:** no extra requirements.
- **SSH route:** uses Windows' own OpenSSH Client
  (`C:\Windows\System32\OpenSSH\ssh.exe`, installed by default on Windows 11,
  optional on Windows 10). Password and passphrase dialogs rely on
  `SSH_ASKPASS` support, which arrived in Win32-OpenSSH 8.6. The 8.1 build that
  ships with Windows 10 lacks it, so use a key without a passphrase or
  ssh-agent there.
- Windows OpenSSH has no connection multiplexing, so the camera HTTPS port
  (Advanced ▸ HTTPS port) is forwarded when the tunnel opens.
- The exe is unsigned, so SmartScreen warns on first run ("More info ▸ Run
  anyway"). Sign it with a code-signing certificate to avoid that.

### Linux (Flatpak)

Built on Linux with flatpak-builder (`linux/org.ptzcontrol.app.yml`) on KDE's Qt 6 runtime from Flathub.
One-time setup on Ubuntu or Debian:

```bash
sudo apt install flatpak
flatpak remote-add --user --if-not-exists flathub \
  https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub org.flatpak.Builder
```

Then:

```bash
# builds dist/PTZ-Control-<version>-x86_64.flatpak
linux/scripts/build.sh
# also installs it for this user
linux/scripts/build.sh --install
# drives the installed app against the mock camera, off screen; saved logins
linux/scripts/test.sh
```

The script builds for the machine's own CPU: on an ARM64 Linux machine it makes
`PTZ-Control-…-aarch64.flatpak`.

The bundle (about 0.6 MB) holds the app, the JetBrains Mono font, icons, the desktop entry and the licence
notices. Qt 6, libcurl, OpenSSL and the OpenSSH client come from the `org.kde.Platform` runtime, which
Flatpak installs from Flathub with the app and keeps updated. It runs on any distribution with Flatpak and
needs no root:

```bash
flatpak install --user PTZ-Control-<version>-x86_64.flatpak
flatpak run org.ptzcontrol.app
```

- The sandbox allows the network, the display (X11 and Wayland), the GPU, `~/.ssh` and the ssh-agent
  socket, and nothing else of the system.
- Windows open through X11 (XWayland on Wayland desktops), falling back to
  native Wayland when no X server exists; `QT_QPA_PLATFORM=wayland` forces it.
- Settings live in `~/.var/app/org.ptzcontrol.app/config/PTZControl/PTZControl.conf`. Shortcuts use Ctrl
  in place of ⌘; the ☰ button holds the menu.
- **SSH route:** uses the runtime's OpenSSH client with your `~/.ssh` keys, config and `known_hosts`, and
  your ssh-agent.

## Test

```bash
# core C API vs. the mock camera, ONVIF and Axis; the login vault
scripts/test-core.sh
# a private test copy of the Mac app vs. the mock camera, off screen; saved logins
macos/scripts/test.sh
# SSH route via a throwaway user-level sshd on 127.0.0.1:2222
scripts/test-ssh.sh
# builds and tests on the Mac, Linux and Windows (through Master Control); one line each
scripts/check.sh
python3 tools/mock-camera.py --port 8080 --user admin --password secret
```

`test-ssh.sh` backs up `~/.ssh/known_hosts` and restores it afterwards.

## Versioning

Versions are `major.minor.patch`. [`VERSION`](VERSION) holds the major and minor number, and the patch number is the count of commits since `VERSION` last changed, so it rises with every push to `main`. Editing `VERSION` (to `1.1`, say) starts the next series at `1.1.0`. `scripts/version.sh` prints the current version, and the builds use it.

## Status

> [!IMPORTANT]
> - **Works today:** ONVIF and Axis cameras, Local and SSH routes, live view and still pictures, aiming on the picture,
>   Measure View and saved logins, on all three systems; the Mac app is the reference.
> - **Partly there:** on Linux and Windows the window's size isn't remembered and Advanced is always open; Linux takes
>   light or dark once, at launch; Windows 10's own SSH client can't show password dialogs.
> - **Not yet:** prebuilt Linux and Windows files on the Releases page, hover text on every control, screen-reader
>   support for the instruments, and language files.

PTZ Control is a testing app, shared publicly so others can benefit from it. It is provided as is: no support is
promised or given. What has been reported and what's done is tracked in the open: [bugs.md](bugs.md) and
[enhancements.md](enhancements.md).

---

## Herb's apps

Apps by dunkelherzmann, each for macOS, Linux and Windows unless it says otherwise.

| &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; | App | What it's for | Status |
|:-:|---|---|---|
| <img src="linux/res/icons/128.png" alt="" width="40" height="40"> | **PTZ Control** | Reads and sets pan, tilt and zoom on ONVIF and Axis cameras | [Available](https://github.com/dunkelherzmann/ptz-control/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/gallery-syncer/main/app/assets/icon-256.png" alt="" width="40" height="40"> | **[Gallery Syncer](https://github.com/dunkelherzmann/gallery-syncer)** | Moves photos and videos, with their metadata, between a folder, Immich, iCloud Photos, Google Photos and Google Drive | [Available](https://github.com/dunkelherzmann/gallery-syncer/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/herbs-download-manager/main/app/assets/icon-128.png" alt="" width="40" height="40"> | **[Herb's Download Manager](https://github.com/dunkelherzmann/herbs-download-manager)** | Downloads over many connections and mirrors, with an Android app | [Available](https://github.com/dunkelherzmann/herbs-download-manager/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/herbs-terminal/main/app/assets/icon-256.png" alt="" width="40" height="40"> | **[Herb's Terminal](https://github.com/dunkelherzmann/herbs-terminal)** | A terminal for administrators: every tab pairs a shell with a file explorer that follows it over SSH | [Available](https://github.com/dunkelherzmann/herbs-terminal/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/herbs-contacts-optimizer/main/app/assets/icon-256.png" alt="" width="40" height="40"> | **[Herb's Contacts Optimizer](https://github.com/dunkelherzmann/herbs-contacts-optimizer)** | Cleans up address books: duplicates, merges, repairs and country codes | [Available](https://github.com/dunkelherzmann/herbs-contacts-optimizer/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/master-control/main/app/assets/icon.png" alt="" width="40" height="40"> | **[Master Control](https://github.com/dunkelherzmann/master-control)** | Lets AI coding agents see and drive a computer, and watch what an app does | [Available](https://github.com/dunkelherzmann/master-control/releases/latest) |
| <img src="https://raw.githubusercontent.com/dunkelherzmann/remixer/main/icon/preview/icon-192.png" alt="" width="40" height="40"> | **[Herb's Remixer](https://github.com/dunkelherzmann/remixer)** | Splits, identifies and tags music (Android) | Early&nbsp;work |

## Credits

The core talks to cameras with [curl](https://curl.se) on macOS and Linux and WinHTTP on Windows, and encrypts saved
logins with [Monocypher](https://monocypher.org). The Linux app is drawn with [Qt 6](https://www.qt.io) and carries
the JetBrains Mono font (SIL OFL 1.1). Each keeps its own licence: see [NOTICES](NOTICES).

MIT licence: use it, change it, share it. See [LICENSE](LICENSE). By dunkelherzmann (github.com/dunkelherzmann).

<p align="center">
  <img src="linux/res/icons/128.png" alt="" width="28"><br>
  <sub>PTZ Control, one of Herb's apps.</sub>
</p>
