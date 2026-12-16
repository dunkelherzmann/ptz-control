#!/bin/sh
# Drives the installed Flatpak (org.ptzcontrol.app) against the mock camera, off screen, and saves screenshots.
# Run 1 types a login, ticks Save login and connects; run 2 starts with a wrong username and fills the camera
# fields from the saved login; run 3 aims on the range plane and moves, over still pictures from a camera whose video
# can't be reached; run 4 plays the camera's live video, turns Show Grid off and aims over it; run 5 double-clicks
# a point of an Axis camera's picture before its view is measured, which measures it and moves there; run 6 does the
# same on an ONVIF camera like a real one and checks the move is corrected from the pictures. It uses its own settings folder and vault file and never touches the user's PTZ
# Control settings, saved logins or windows.
# Usage: linux/scripts/test.sh [screenshot.png]   (default: .build/test/flatpak.png)
# With PTZ_TEST_BUILD set to a finished build folder (linux/scripts/build.sh leaves one in .build/flatpak/build), it
# drives that build through `flatpak build` instead, on the installed runtime, so the user's installed copy stays
# as it is: scripts/check.sh tests a branch that way.
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ID=org.ptzcontrol.app
SHOT="$(realpath -m "${1:-$ROOT/.build/test/flatpak.png}")"
SHOTS="$(dirname "$SHOT")"
WORK="$(mktemp -d "$ROOT/.build/test-XXXXXX")"
mkdir -p "$SHOTS" "$WORK/config/PTZControl"
trap 'kill "$MOCK" "${STILL_MOCK:-}" "${REAL_MOCK:-}" 2>/dev/null || true; rm -rf "$WORK"' EXIT

PORT=18080
python3 -u "$ROOT/tools/mock-camera.py" --port "$PORT" >"$WORK/mock.log" 2>&1 &
MOCK=$!
settings() {  # camera username [port] [vendor: 0 ONVIF, 1 Axis]
    printf '[General]\nRoute=0\nVendor=%s\nCameraHost=127.0.0.1\nCameraPort=%s\nCameraUser=%s\n' "${3:-0}" "${2:-$PORT}" "$1" \
        > "$WORK/config/PTZControl/PTZControl.conf"
}
VAULT="$WORK/logins.vault"
printf 'PTZ Control logins 1\nplain\n' >"$VAULT"
chmod 600 "$VAULT"
sleep 1

# The master-control skill watches each run when it's installed (PTZ_NO_OBSERVE=1 skips it): a crash, a write
# outside the test folders or a change to the real app's data fails the run; its verdict lands in app.log.
OBSERVER="$HOME/.agents/library/master-control/scripts/observer.py"
RUNS=0
rm -rf "$SHOTS/observer"
RUN_TIMEOUT=90
run() {  # extra --env options...
    RUNS=$((RUNS + 1))
    if [ -n "${PTZ_TEST_BUILD:-}" ]; then
        set -- flatpak build --share=network --filesystem="$WORK" --filesystem="$SHOTS" \
            --env=QT_QPA_PLATFORM=offscreen --env=PTZ_VAULT_PATH="$VAULT" "$@" \
            "$PTZ_TEST_BUILD" sh -c 'XDG_CONFIG_HOME="$1" exec ptz-control' sh "$WORK/config"
    else
        set -- flatpak run --filesystem="$WORK" --filesystem="$SHOTS" --command=sh \
            --env=QT_QPA_PLATFORM=offscreen --env=PTZ_VAULT_PATH="$VAULT" "$@" \
            "$ID" -c 'XDG_CONFIG_HOME="$1" exec ptz-control' sh "$WORK/config"
    fi
    # Flatpak sets XDG_CONFIG_HOME itself, so the test settings folder is chosen inside the sandbox.
    if [ -f "$OBSERVER" ] && [ -z "${PTZ_NO_OBSERVE:-}" ]; then
        python3 "$OBSERVER" run --out "$SHOTS/observer" --name "run $RUNS" --timeout "$RUN_TIMEOUT" --allow "$WORK/" \
            --allow "$SHOTS/" --guard "$HOME/.var/app/$ID" --log "$WORK/app.log" -- "$@" >>"$WORK/app.log" 2>&1 || true
    else
        timeout "$RUN_TIMEOUT" "$@" >>"$WORK/app.log" 2>&1 || true
    fi
}
observed() {  # run number: fails the run when the observer found a problem in it
    [ -f "$OBSERVER" ] && [ -z "${PTZ_NO_OBSERVE:-}" ] || return 0
    verdict="$(python3 -c 'import json, sys
last = json.loads(open(sys.argv[1]).read().splitlines()[-1])
print("\n".join("     " + json.dumps(p)[:300] for p in last["problems"]))' "$SHOTS/observer/summaries.jsonl" 2>&1)" \
        || verdict="     the observer left no verdict"
    check "run $1: no crash, stray write or change to the real app's data (master-control)" "$([ -z "$verdict" ] && echo 0 || echo 1)"
    [ -z "$verdict" ] || printf '%s\n' "$verdict"
}
FAIL=0
check() {  # description, condition result
    if [ "$2" = 0 ]; then printf 'ok   %s\n' "$1"; else printf 'FAIL %s\n' "$1"; FAIL=1; fi
}

# The build says the version the repository gives (About and the log show the core's, a whole string in the program).
# An installed copy may be of another commit.
if [ -n "${PTZ_TEST_BUILD:-}" ]; then
    VERSION="$(sh "$ROOT/scripts/version.sh")"
    check "the program carries version $VERSION" "$(python3 -c 'import sys; sys.exit(("\0" + sys.argv[1] + "\0").encode() not in open(sys.argv[2], "rb").read())' \
        "$VERSION" "$PTZ_TEST_BUILD/files/bin/ptz-control" && echo 0 || echo 1)"
fi
moves() { grep -c '^mock: onvif AbsoluteMove' "$WORK/mock.log" || true; }

# Run 1: typed login, Save login ticked; connect, move, return to the start.
settings admin
rm -f "$SHOT"
run --env=PTZ_PASSWORD=secret --env=PTZ_SNAPSHOT_PATH="$SHOT" --env=PTZ_SNAPSHOT_RETURN=1 --env=PTZ_SNAPSHOT_SAVE_LOGIN=1 \
    --env=PTZ_SNAPSHOT_LOGIN_NAME=cam1 --env=PTZ_MENU_REPORT="$WORK/menus.txt"
REQUESTS="$(grep -c '"POST ' "$WORK/mock.log" || true)"
check "run 1 connected and moved ($REQUESTS camera requests)" "$([ "$(moves)" -ge 1 ] && echo 0 || echo 1)"
check "run 1 saved the camera login" \
    "$(printf 'camera\tcam1\tadmin\tsecret\n' | grep -qxF -f - "$VAULT" && echo 0 || echo 1)"
check "the vault file is private (0600)" "$([ "$(stat -c %a "$VAULT")" = 600 ] && echo 0 || echo 1)"
check "window picture saved" "$([ -s "$SHOT" ] && echo 0 || echo 1)"
check "Main Menu button in the window and in Manage Logins" \
    "$(grep -qx 'main menu button: yes' "$WORK/menus.txt" && grep -qx 'manage logins main menu button: yes' "$WORK/menus.txt" && echo 0 || echo 1)"
check "Main Menu holds the Mac's menus in order" \
    "$([ "$(grep -v ':' "$WORK/menus.txt" | grep -v '^ ' | paste -sd,)" = 'PTZ Control,Edit,Camera,View,Window,Help' ] && echo 0 || echo 1)"
check "a Main Menu command acts" "$(grep -qx 'menu command acts: theme System -> Green Phosphor' "$WORK/menus.txt" && echo 0 || echo 1)"
observed 1
BEFORE="$(moves)"

# Run 2: wrong username in the settings, no PTZ_PASSWORD: only the saved login can connect.
settings nobody
LOGINS="$SHOTS/flatpak-logins.png"
rm -f "$LOGINS" "$SHOTS/flatpak-logins-form.png"
run --env=PTZ_SNAPSHOT_PATH="$SHOTS/flatpak-saved-login.png" --env=PTZ_SNAPSHOT_USE_LOGIN=1 \
    --env=PTZ_SNAPSHOT_LOGINS_PATH="$LOGINS"
check "run 2 connected with the saved login and moved" "$([ "$(moves)" -gt "$BEFORE" ] && echo 0 || echo 1)"
observed 2
check "Manage Logins and form pictures saved" \
    "$([ -s "$LOGINS" ] && [ -s "$SHOTS/flatpak-logins-form.png" ] && echo 0 || echo 1)"
check "still one camera login" "$([ "$(grep -c '^camera' "$VAULT")" = 1 ] && echo 0 || echo 1)"

# Run 3: still pictures, from a camera whose video can't be reached. A picture comes on connect, pan 0.45, tilt 0.3 is
# aimed at on the range plane over it, the camera moves there, and a new picture comes once it stops.
STILL_PORT=18083
python3 -u "$ROOT/tools/mock-camera.py" --port "$STILL_PORT" --video none >"$WORK/mock-still.log" 2>&1 &
STILL_MOCK=$!
sleep 1
settings admin "$STILL_PORT"
PICTURE="$SHOTS/flatpak-picture.png"
rm -f "$PICTURE" "$SHOTS/flatpak-picture-aim.png" "$SHOTS/flatpak-picture-moving.png"
run --env=PTZ_PASSWORD=secret --env=PTZ_SNAPSHOT_PICTURE=1 --env=PTZ_SNAPSHOT_PATH="$PICTURE" \
    --env=PTZ_SNAPSHOT_AIM_PATH="$SHOTS/flatpak-picture-aim.png" --env=PTZ_SNAPSHOT_MOVING_PATH="$SHOTS/flatpak-picture-moving.png" \
    --env=PTZ_SNAPSHOT_LIVE_PATH="$WORK/live3.txt"
check "run 3 took a picture, then a new one after the move" \
    "$([ "$(grep -c '^mock: picture' "$WORK/mock-still.log" || true)" -ge 2 ] && echo 0 || echo 1)"
check "run 3 moved to the pan and tilt aimed at on the range plane" \
    "$(grep -q '^mock: onvif absolute move to pan=0.4500 tilt=0.3000' "$WORK/mock-still.log" && echo 0 || echo 1)"
check "run 3 fell back to still pictures" "$(grep -qx 'no live view' "$WORK/live3.txt" 2>/dev/null && echo 0 || echo 1)"
check "camera-picture pictures saved" "$([ -s "$PICTURE" ] && [ -s "$SHOTS/flatpak-picture-aim.png" ] && echo 0 || echo 1)"
observed 3

# Run 4: the live view. The camera's H.264 video plays under the range plane, and aiming on it moves the camera. Show
# Grid is turned off first (the window picture shows the plane without its grid), and stays off for the next launch.
settings admin
LIVE="$SHOTS/flatpak-live.png"
rm -f "$LIVE"
MOVES_BEFORE="$(grep -c '^mock: onvif absolute move to' "$WORK/mock.log" || true)"
run --env=PTZ_PASSWORD=secret --env=PTZ_SNAPSHOT_PICTURE=1 --env=PTZ_SNAPSHOT_PATH="$LIVE" --env=PTZ_SNAPSHOT_HIDE_GRID=1 \
    --env=PTZ_SNAPSHOT_LIVE_PATH="$WORK/live4.txt"
check "run 4 played the camera's video ($(cat "$WORK/live4.txt" 2>/dev/null))" \
    "$(grep -qx 'H.264 · 320 × 180' "$WORK/live4.txt" 2>/dev/null; echo $?)"
check "run 4 started the video over RTSP" "$(grep -q '^mock: rtsp play' "$WORK/mock.log" && echo 0 || echo 1)"
check "run 4 aimed on the range plane over the video" \
    "$([ "$(grep -c '^mock: onvif absolute move to' "$WORK/mock.log" || true)" -gt "$MOVES_BEFORE" ] && echo 0 || echo 1)"
check "Show Grid off is remembered" \
    "$(grep -qx 'ShowGrid=false' "$WORK/config/PTZControl/PTZControl.conf" && echo 0 || echo 1)"
check "live view picture saved" "$([ -s "$LIVE" ] && echo 0 || echo 1)"
observed 4

# Run 5: an Axis camera whose view isn't measured yet. Double-clicking a point of its picture (half way to the right
# edge, a quarter of the way to the bottom) measures the view, then moves so that point comes to the centre: the mock
# draws a 60 x 35 degree view through a lens, so that point is pan 16.10, tilt -4.46 from pan 0, tilt 0.
settings admin "$STILL_PORT" 1
printf 'ShowGrid=true\n' >>"$WORK/config/PTZControl/PTZControl.conf"
MEASURED="$SHOTS/flatpak-measured.png"
rm -f "$MEASURED"
run --env=PTZ_PASSWORD=secret --env=PTZ_SNAPSHOT_PICTURE=1 --env=PTZ_SNAPSHOT_PATH="$MEASURED" \
    --env=PTZ_SNAPSHOT_MEASURE_AT=0.5,-0.25 --env=PTZ_SNAPSHOT_WAIT=45
LAST="$(grep '^mock: axis absolute move' "$WORK/mock-still.log" | tail -1)"
check "run 5 measured the view and moved to the point double-clicked ($LAST)" "$(printf '%s\n' "$LAST" | awk '{
    for (i = 1; i <= NF; i++) { split($i, kv, "="); v[kv[1]] = kv[2] }
    exit !(v["pan"] > 15.7 && v["pan"] < 16.5 && v["tilt"] < -4.3 && v["tilt"] > -4.65) }'; echo $?)"
check "run 5 remembered the measured view for this camera" \
    "$(grep -q "^Views%20axis%20127.0.0.1%3A$STILL_PORT=." "$WORK/config/PTZControl/PTZControl.conf" && echo 0 || echo 1)"
check "measured-view picture saved" "$([ -s "$MEASURED" ] && echo 0 || echo 1)"
observed 5

# Run 6: an ONVIF camera like a real one (its units are degrees seen through a lens, each move lands 2% short, and
# its pictures trail it by a second). Double-clicking a point measures the view, moves there, then corrects from the
# pictures until the point is at the centre. The mock logs where each picture really points: the last must show what
# the picture before the move showed at that point (0.6 of the way to the right edge, 0.4 to the bottom; 60 x 35
# degrees), within 0.2 degrees.
REAL_PORT=18084
python3 -u "$ROOT/tools/mock-camera.py" --port "$REAL_PORT" --video none --onvif-real --picture-lag 1 >"$WORK/mock-real.log" 2>&1 &
REAL_MOCK=$!
sleep 1
settings admin "$REAL_PORT"
CORRECTED="$SHOTS/flatpak-corrected.png"
rm -f "$CORRECTED"
RUN_TIMEOUT=150
run --env=PTZ_PASSWORD=secret --env=PTZ_SNAPSHOT_PICTURE=1 --env=PTZ_SNAPSHOT_PATH="$CORRECTED" \
    --env=PTZ_SNAPSHOT_MEASURE_AT=0.6,-0.4 --env=PTZ_SNAPSHOT_WAIT=90
RUN_TIMEOUT=90
kill "$REAL_MOCK" 2>/dev/null || true
LANDED="$(awk '
    /^mock: onvif truth/ { split($4, a, "="); split($5, b, "="); tp = a[2]; tt = b[2]; if (click) { ep = tp; et = tt; n++ } }
    /^mock: onvif absolute move/ { split($6, a, "="); split($7, b, "=");
        if (!click && a[2] + 0 != 0 && b[2] + 0 != 0) { click = 1; sp = tp; st = tt } else if (click) moves++ }
    END {
        r = atan2(1, 1) / 45; p = sp * r; t = st * r; tx = 0.6 * sin(30 * r) / cos(30 * r); ty = -0.4 * sin(30 * r) / cos(30 * r) * 270 / 480
        fx = cos(t) * sin(p); fy = cos(t) * cos(p); fz = sin(t)
        x = fx + tx * cos(p) - ty * sin(t) * sin(p); y = fy - tx * sin(p) - ty * sin(t) * cos(p); z = fz + ty * cos(t)
        wp = atan2(x, y) / r; wt = atan2(z, sqrt(x * x + y * y)) / r
        printf "%d corrections; pan %.3f want %.3f, tilt %.3f want %.3f\n", moves, ep, wp, et, wt
        exit !(click && moves >= 1 && (ep - wp) ^ 2 < 0.04 && (et - wt) ^ 2 < 0.04) }' "$WORK/mock-real.log")"
check "run 6 corrected the move until the double-clicked point was at the centre ($LANDED)" "$?"
check "corrected-move picture saved" "$([ -s "$CORRECTED" ] && echo 0 || echo 1)"
observed 6

if [ "$FAIL" = 0 ]; then
    if [ -n "${PTZ_TEST_BUILD:-}" ]; then TESTED="build in $PTZ_TEST_BUILD"
    else TESTED="$(flatpak info "$ID" | sed -n 's/^ *Version: //p')"; fi
    printf 'PASS %s %s: pictures in %s\n' "$ID" "$TESTED" "$SHOTS"
else
    cat "$WORK/app.log" "$WORK/mock.log" "$WORK/mock-still.log" "$WORK/mock-real.log" "$WORK/config/PTZControl/PTZControl.conf"
    exit 1
fi
