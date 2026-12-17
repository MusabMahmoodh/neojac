#!/bin/sh
set -e
APP=web_app
cd "$(dirname "$0")"
neojac build "$APP" ${RELEASE:+--release}
BIN=$(ls -d "$PWD"/dist/"$APP"-* | head -n 1)
[ -d "$BIN" ] && BIN=$BIN/$APP
VAR=JAC_$(echo "$APP" | tr 'a-z-' 'A-Z_')
exec env "${VAR}_LISTEN=${HOST:-127.0.0.1}:${PORT:-8000}" "${VAR}_DATA=${DATA:-$PWD/data}" "$BIN"
