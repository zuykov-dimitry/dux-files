#!/usr/bin/env bash
# Baseline: dfiles files.list over a gvfs path. Usage: measure.sh <dir> [reps]
set -eu
DIR="${1:?usage: measure.sh <dir> [reps]}"; REPS="${2:-3}"
BIN="$(cd "$(dirname "$0")/.." && pwd)/core/bin/dfiles"
pkill -f "dfiles daemon" 2>/dev/null || true; sleep 0.5
"$BIN" daemon >/tmp/dfiles-daemon.log 2>&1 &
DPID=$!; sleep 1; trap 'kill $DPID 2>/dev/null || true' EXIT
echo "== dir: $DIR =="
n=$("$BIN" ipc files.list path="$DIR" limit=1 --json | grep -o '"total": [0-9]*' | grep -o '[0-9]*')
echo "entries: ${n:-?}"
for i in $(seq 1 "$REPS"); do
  s=$EPOCHREALTIME
  "$BIN" ipc files.list path="$DIR" limit=5000 >/dev/null
  e=$EPOCHREALTIME
  awk -v s="$s" -v e="$e" -v i="$i" '{printf "rep %d: %.2f s\n", i, e-s}'
done
