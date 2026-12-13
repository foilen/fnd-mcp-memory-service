#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "Response of 'memory server --help':"
nix --extra-experimental-features 'nix-command flakes' run . -- server --help | head -30
echo

cleanup() {
    if [ -n "${APP_PID:-}" ] && kill -0 "$APP_PID" 2>/dev/null; then
        kill "$APP_PID"
        wait "$APP_PID" 2>/dev/null || true
    fi
    rm -rf _test
}
trap cleanup EXIT

mkdir -p _test

HTTP_PORT=18000 \
STATE_DIR=$PWD/_test \
nix --extra-experimental-features 'nix-command flakes' run . &
APP_PID=$!

for i in $(seq 1 90); do
    if curl -s -o /dev/null http://127.0.0.1:18000/api/health; then
        break
    fi
    sleep 1
done

echo "Health check:"
curl -sf http://127.0.0.1:18000/api/health
echo
