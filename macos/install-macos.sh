#!/bin/sh
# Keep the entire installer in a function so a truncated pipe cannot run it.
fail() { echo "$*" >&2; exit 1; }

install_ptz() {
    set -eu
    base=https://github.com/dunkelherzmann/ptz-control/releases
    version=
    if [ "$#" -gt 0 ]; then
        if [ "$#" != 2 ] || [ "$1" != --version ]; then fail "Usage: sh $0 [--version 1.1.0]"; fi
        version=${2#v}
        case $version in *[!0-9.]*|'') fail "Invalid version" ;; esac
        printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail "Invalid version"
        url=$base/download/v$version
    else
        url=$base/latest/download
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    curl -fsSL "$url/SHA256SUMS.txt" -o "$tmp/sums"
    # Accept only one exact release filename. Never use a manifest path.
    entry=$(awk -v v="$version" '
        { sub(/\r$/, ""); sub(/^\*/, "", $2) }
        NF == 2 && length($1)==64 && $1 ~ /^[a-fA-F0-9]+$/ &&
        $2 ~ /^PTZ-Control-[0-9]+\.[0-9]+\.[0-9]+-macOS\.zip$/ {
            if (!v || $2 == "PTZ-Control-" v "-macOS.zip") { print tolower($1), $2; n++ }
        }
        END { if (n != 1) exit 1 }
    ' "$tmp/sums") || fail "Missing or ambiguous package in SHA256SUMS.txt"
    name=${entry#* }
    echo "Downloading $name"
    curl -fsSL "$url/$name" -o "$tmp/$name"
    actual=$(shasum -a 256 "$tmp/$name")
    [ "${actual%% *}" = "${entry%% *}" ] || fail "SHA256 mismatch for $name"
    echo "Verified $name"
    ditto -x -k "$tmp/$name" "$tmp"
    app='PTZ Control.app'
    src=$tmp/$app
    [ -x "$src/Contents/MacOS/PTZControl" ] || fail "Missing PTZControl executable"
    xattr -dr com.apple.quarantine "$src"
    dir=/Applications
    if [ ! -w "$dir" ] || { [ -d "$HOME/Applications/$app" ] && [ ! -d "$dir/$app" ]; }; then
        dir=$HOME/Applications
        mkdir -p "$dir"
    fi
    dest=$dir/$app
    stage=$(mktemp -d "$dir/.ptz.XXXXXXXX")
    trap 'rm -rf "$tmp"; rmdir "$stage" 2>/dev/null || true' EXIT
    ditto "$src" "$stage/new.app"

    # Ask only the instance at this path to quit, without launching a stopped app.
    running=$(osascript -l JavaScript - "$dest" <<'JXA'
ObjC.import('AppKit')
function run(argv) {
    const apps = $.NSWorkspace.sharedWorkspace.runningApplications
    let found = false
    for (let i = 0; i < apps.count; ++i) {
        const app = apps.objectAtIndex(i)
        if (ObjC.unwrap(app.bundleURL.path) !== argv[0]) continue
        found = true
        app.terminate
        for (let j = 0; j < 100 && !app.terminated; ++j) delay(0.2)
        if (!app.terminated) throw Error("Please quit PTZ Control and retry")
    }
    return found ? "yes" : "no"
}
JXA
    )
    if [ -e "$dest" ]; then
        mv "$dest" "$stage/old.app"
    fi
    if ! mv "$stage/new.app" "$dest"; then
        if [ -d "$stage/old.app" ]; then mv "$stage/old.app" "$dest"; fi
        fail "Cannot install $dest"
    fi
    if [ -d "$stage/old.app" ]; then
        rm -rf "$stage/old.app" 2>/dev/null || echo "Previous app retained at $stage/old.app (permission denied)" >&2
    fi
    echo "Installed $dest"
    if [ "$running" = yes ]; then open "$dest"; echo "Reopened PTZ Control"; fi
}
install_ptz "$@"
