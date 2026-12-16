# Working in PTZ Control

Notes for coding agents: what is particular to this project. `SPECIFICATION.md` says how the app works, `README.md`
how to build and install it, `enhancements.md` and `bugs.md` what was asked for and what each system still lacks.
The repository is public, and `main` changes only by a merged pull request.

## Layout

- `core/`: the shared C++20 core. All camera, HTTP, SSH and video work is here, behind the C functions of
  `core/include/ptzcore.h`. A new core function needs a call in each of the three windows.
- `macos/` (Swift and AppKit, the reference), `linux/` (Qt 6, Flatpak `org.ptzcontrol.app`), `windows/` (Win32).
- `tools/mock-camera.py`: the ONVIF and Axis camera every test uses. `legacy/` is the original script; leave it.
- A Rust core with one egui window is planned (`enhancements.md`); nothing of it is built yet.

## Build and test

Each system's version is built and tested on its own computer.

- Mac: `macos/scripts/build.sh`, `scripts/test-core.sh`, `macos/scripts/test.sh`.
- Linux: `linux/scripts/build.sh`, `scripts/test-core.sh`, `linux/scripts/test.sh`.
- Windows: `windows\scripts\build.ps1` (`-NoDesktopCopy` leaves the desktop's copy alone), `windows\scripts\test.ps1`.
- `scripts/check.sh [-w] [mac linux windows]` runs all of that on the three computers through Master Control. Run it
  before merging: GitHub only builds the Linux and Windows versions and runs no app tests. A machine marked down (`slot.py
  down`) is skipped as "skipped (down), owed" and its check added to the agent queue's `owed-checks.md`
  (`node --test scripts/check-down-test.mjs`).
- `scripts/test-ssh.sh` tests the SSH route. It changes `~/.ssh/known_hosts` while it runs and puts it back.

## Traps

- Connecting must never move the camera.
- `core/include/ptz_version.h` is generated (`scripts/version.sh --header`, `build.ps1`): never edit or commit it.
- The app tests drive a private test copy with its own settings and vault. Never point one at the installed app.
- The tests' mock cameras use fixed ports (8080 and up, 18080 and up), so run one check at a time on a computer.
- `linux/scripts/test.sh` drives the *installed* Flatpak unless `PTZ_TEST_BUILD` names a build folder.
- Two core tests are timing-sensitive on GitHub's Mac (`bugs.md`): if only those fail, run the job again.
