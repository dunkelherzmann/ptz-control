# Bugs

Every bug reported for PTZ Control, oldest first. New reports are added at the end and nothing is removed.
A box is ticked once the fix has shipped. A bug that affects several platforms has a box for each, and its main box is ticked when they're all done.
Items marked *found in testing* were found while testing other work, not reported by a user.

- [x] **Mac: clicking a login in Manage Logins crashes the app.** Selecting a row reloaded the list, which selected the row again, until the stack ran out. *Reported 2026-11-08 (1.0.49).* Mac only: the Linux and Windows lists update only their buttons on selection. Fixed in #13; released in [1.0.54](https://github.com/dunkelherzmann/ptz-control/releases/tag/v1.0.54).
- [x] **Manage Logins opens on the wrong list.** Choosing Manage Logins… from the SSH host's Login menu should show SSH Logins, and from the camera's Login menu Camera Logins. *Reported 2026-11-08 (1.0.60).* Mac, Linux and Windows. Fixed in #17; released in [1.0.65](https://github.com/dunkelherzmann/ptz-control/releases/tag/v1.0.65).
  - [x] Mac
  - [x] Linux
  - [x] Windows
- [x] **The core test sometimes ran before its mock camera was listening.** `scripts/test-core.sh` paused one second after starting the mock, and on a busy GitHub macOS runner both connect checks failed with "Camera unreachable". It now waits until the port answers, up to 10 seconds. *Found in testing, 2026-11-12 · Mac (GitHub's build).*
- [x] **Windows: Digest sign-in never answered** (*found in testing* 2026-11-14, Windows). WinHTTP accepted the camera's username and password but resent the request without an answer to the Digest challenge, so camera pictures (and every Axis request) got HTTP 401. The core now answers the challenge itself (MD5 or SHA-256 through Windows' CNG), as curl does on the Mac and Linux. Fixed in #5.
- [ ] **Windows: the target row overlaps at the smallest window width** (*found in testing* 2026-11-14, Windows). At about 1020 px wide, Return to Start covers the Move button and the Zoom field; the fields and buttons should shrink or wrap as on the Mac.
- [x] **The range plane doesn't match the picture, so a double-click moves the camera somewhere else** (reported 2026-11-18, Axis on the Mac; all platforms share the design). The plane squeezes the camera's whole range (360° of pan, 90° of tilt) into the picture's frame, while the picture shows only the camera's field of view, so a point of the picture and the pan/tilt under it disagree, and the shading beyond the range's edges covers part of the picture. The picture should be a window onto a much larger plane, 0,0 fixed on it, at the picture's own scale, with nothing covering the video. The core now measures the picture's width per zoom (Camera ▸ Measure View, or on the first double-click at a zoom) and draws the plane through a lens model at the picture's own scale.
  - [x] Mac (#11)
  - [x] Linux (#15)
  - [x] Windows (#15)
- [x] **`scripts/test-core.sh` doesn't build on Linux** (*found in testing* 2026-11-18, Linux). `tests/core-smoke.c` calls `usleep`, which glibc hides under `-std=c11`, so clang stops with an implicit-declaration error. With `-D_DEFAULT_SOURCE` added (or `#define _DEFAULT_SOURCE` at the top of the test) every check passes. Fixed in #15 (`#define _DEFAULT_SOURCE` at the top of the file).
- [x] **ONVIF cameras drift a little off the double-clicked point** (reported 2026-11-19, ONVIF on the Mac). The camera's own positioning lands slightly off, and the plane's linear scale for ONVIF units ignores the lens, so the point doesn't quite reach the centre. The move is now checked from the pictures and corrected (spec I14): on a mock ONVIF camera that lands 2% short through a lens, the miss goes from 1.3–1.9° to under 0.15°.
  - [x] Mac (#12)
  - [x] Linux (#16)
  - [x] Windows (#16)
- [x] **On a real ONVIF camera the corrections overshoot back and forth, and the readouts freeze meanwhile** (reported 2026-11-19 with a video, Bosch/Milesight ONVIF over SSH, at night in rain; 1.0.91). Each correction went about twice too far (the point landed −0.20, then +0.15 of the half picture from the centre), so the camera swung around and ended off; pan and tilt and the plane stayed frozen for the whole move. The view's scale was too wide: measured through raindrops on the dome, which stay put as the camera turns, or from pictures that trailed the camera. Corrections now measure each turn's real effect and scale the next by it, keep the best place, wait for a picture that has changed and settled, and teach the plane the scale they find; measuring the view waits for changed pictures too; the readings show while it works (spec I14).
  - [x] Mac (#14)
  - [x] Linux (#16)
  - [x] Windows (#16)
- [ ] **The Mac test's run 2 (saved login) failed once** (*found in testing* 2026-11-19, Mac): "run 2 connected with the saved login and moved" failed in one run and passed on the next with no change to that code.
- [ ] **Mac: SSH questions default to Continue** (*found in testing*, Mac; from `macos/pending.md`). The "SSH host key changed" question and other SSH yes/no prompts make Continue the default button, so Return replaces a stored host key. They should default to Cancel, as on Windows and Linux. (§5 S2, S3)
  - [ ] Mac
- [ ] **Linux: the app doesn't follow a light/dark switch while it runs** (*found in testing*, Linux; from `linux/pending.md`). It reads the desktop's setting once, at launch; the Mac and Windows versions follow the switch. Listen for the portal's color-scheme change and reapply. (§12 A2)
  - [ ] Linux
- [ ] **Windows: the web interface fails through SSH when the camera redirects to another HTTPS port** (*found in testing*, Windows; from `windows/pending.md`). Windows OpenSSH has no connection sharing, so only the HTTPS port set under Advanced is forwarded, when the tunnel opens; the Mac forwards the port the camera redirects to, when it's needed. Forward on demand with a second `ssh` process, or say in the log which port to set. (§5 S6, §10 W1)
  - [ ] Windows
- [ ] **Windows: SSH dialogs need Win32-OpenSSH 8.6 or later** (*found in testing*, Windows; from `windows/pending.md`). The 8.1 client in Windows 10 can't relay password, passphrase or MFA prompts. Not checked what the app shows then; it should say so plainly in the status message and the log. (§5 S2)
  - [ ] Windows
- [ ] 2026-11-28 (Mac): **Two core tests fail at random on the Mac CI runner.** *Found in testing* (PR #22's macOS check failed twice on a docs-only change, then passed): the video frame count and the "point at the centre" check are timing-sensitive.
  - [ ] Mac
- [x] 2026-11-30 (Mac, Linux, Windows): **No test checked the version the app shows**, so a wrong one could ship unseen. *Found in testing* (`directive.py facts`); the version itself was right. `tests/version-smoke.cpp` and each system's `test` script now compare it with the one the repository gives. #24
  - [x] Mac
  - [x] Linux
  - [x] Windows
- [x] 2026-11-30 (Mac, Linux, Windows): **`scripts/check.sh` could pass without testing anything.** *Found in testing*: it said a machine passed "(0 checks)" when no app check ran there. It now fails and says so. #25
  - [x] Mac
  - [x] Linux
  - [x] Windows
- [x] 2026-11-30: **There was no `CLAUDE.md`**, so every session had to work out the layout and the test commands again. *Found in testing*. #25
- [ ] 2026-12-07: **The README's window picture cuts the log's top line in half.** The picture comes from the measured-view run of `macos/scripts/test.sh`, where the log is scrolled to its end; a retake with the top line whole (or a taller window) fixes it. *Found by the Designer, README round 2*. #35
- [x] 2026-12-17 (Mac, Linux, Windows): **Three unbounded spots the security review found before 1.0.164.** A camera picture whose header claimed an enormous height made the core reserve gigabytes; `connect_within` could write past `select`'s set with 1024 or more descriptors open; on Windows a video display offset past the frame wrapped the crop size. Each now has a bound. *Found in the security review*.
  - [x] Mac
  - [x] Linux
  - [x] Windows
- [ ] 2026-12-18 (Mac, Linux, Windows): **The release's installers job fails shellcheck.** SC2015 (`A && B || C` is not if-then-else) fires on line 10 of both shell installers, `macos/install-macos.sh` and `linux/install-linux.sh`, so the job stopped and the 1.0.164 installers were attached to the release by hand. *Found in the 1.0.164 release*.
  - [ ] Mac
  - [ ] Linux
  - [ ] Windows
- [ ] 2026-12-18 (Windows): **The Windows test of the double-click move to the centre is flaky.** It fails now and then and passes when run again, with no change to the code. *Found in the 1.0.164 release checks*.
  - [ ] Windows
