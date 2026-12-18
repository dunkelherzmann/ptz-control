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
        $2 ~ /^PTZ-Control-[0-9]+\.[0-9]+\.[0-9]+-x86_64\.flatpak$/ {
            if (!v || $2 == "PTZ-Control-" v "-x86_64.flatpak") { print tolower($1), $2; n++ }
        }
        END { if (n != 1) exit 1 }
    ' "$tmp/sums") || fail "Missing or ambiguous package in SHA256SUMS.txt"
    name=${entry#* }
    echo "Downloading $name"
    curl -fsSL "$url/$name" -o "$tmp/$name"
    actual=$(sha256sum "$tmp/$name")
    [ "${actual%% *}" = "${entry%% *}" ] || fail "SHA256 mismatch for $name"
    echo "Verified $name"
    id=org.ptzcontrol.app
    instances() {
        list=$(flatpak ps --columns=application,child-pid) || return 1
        printf '%s\n' "$list" | awk -v id="$id" '$1 == id {print $2}'
    }
    pids=$(instances)
    if [ -n "$pids" ]; then
        # Request a window close on X11. Wayland may require the user to close it.
        echo "Waiting for PTZ Control to quit. Close its window if it stays open."
        if command -v wmctrl >/dev/null; then
            for pid in $pids; do
                for win in $(wmctrl -lp | awk -v pid="$pid" '$3 == pid {print $1}'); do
                    wmctrl -ic "$win" || true
                done
            done
        fi
        count=0
        while :; do
            remaining=$(instances)
            [ -n "$remaining" ] || break
            count=$((count+1))
            [ "$count" -lt 60 ] || fail "PTZ Control is still running"
            sleep 1
        done
    fi
    flatpak install --user --noninteractive -y --reinstall "$tmp/$name" </dev/null
    echo "Installed $id for this user"
    if [ -n "$pids" ]; then
        nohup flatpak run --user "$id" </dev/null >/dev/null 2>&1 &
        echo "Requested restart of PTZ Control"
    fi
}
install_ptz "$@"
