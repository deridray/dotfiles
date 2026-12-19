#!/bin/sh
set -eu
cd "$(dirname "$0")"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
bin="$cache/display-power"
if [ ! -x "$bin" ] || [ display.c -nt "$bin" ] || [ output-power.xml -nt "$bin" ]; then
    mkdir -p "$cache"
    tmp=$(mktemp -d "$cache/build.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    wayland-scanner client-header output-power.xml "$tmp/output-power.h"
    wayland-scanner private-code output-power.xml "$tmp/output-power.c"
    cc -Wall -Wextra -O2 -I"$tmp" display.c "$tmp/output-power.c" -lwayland-client -o "$tmp/display"
    mv "$tmp/display" "$bin"
    rm -rf "$tmp"
    trap - EXIT
fi
[ "${1:-}" = --build ] && exit 0
exec "$bin" "$@"
