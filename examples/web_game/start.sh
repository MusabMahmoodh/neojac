#!/bin/sh
set -e
APP=web_game
cd "$(dirname "$0")"
neojac build "$APP" --release
BIN=$(ls "$PWD"/dist/"$APP"-*/"$APP" 2> /dev/null | head -n 1)
[ -n "$BIN" ] || { echo "start.sh: no $APP program in dist/" >&2; exit 1; }
VAR=JAC_$(echo "$APP" | tr 'a-z-' 'A-Z_')
exec env "${VAR}_LISTEN=${HOST:-127.0.0.1}:${PORT:-8000}" "${VAR}_DATA=${DATA:-$PWD/data}" "$BIN"
