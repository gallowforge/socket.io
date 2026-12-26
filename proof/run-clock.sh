#!/usr/bin/env bash
# One mocha suite of engine.io at several clocks. Only mocha sees the moved clock (libfaketime, offset form).
# usage: run-clock.sh <default|compat-v3|uws> <out dir>      (run in packages/engine.io, after compiling)
set -u
SUITE=$1; OUT=$2; mkdir -p "$OUT"
LIB=/usr/lib/x86_64-linux-gnu/faketime/libfaketime.so.1
case $SUITE in
  compat-v3) export EIO_CLIENT=3 ;;
  uws) export EIO_WS_ENGINE=uws ;;
esac
bad=0
for at in ${CLOCKS:-now 2026-12-15T07:40:00 2026-12-15T07:50:00 2031-12-26T12:00:00 2036-12-01T12:00:00}; do
  f="$OUT/$SUITE-${at//:/-}"
  (
    if [ "$at" != now ]; then
      off=$(( $(date -u -d "$at" +%s) - $(date -u +%s) )); [ $off -ge 0 ] && off="+$off"
      export LD_PRELOAD=$LIB FAKETIME="$off" DONT_FAKE_MONOTONIC=1 NO_FAKE_STAT=1
    fi
    node -p '"clock seen by node: " + new Date().toISOString()'
    npx mocha --exit
  ) > "$f.log" 2>&1
  rc=$?
  echo "RESULT $SUITE at=$at exit=$rc $(grep -m1 -o 'node: .*' "$f.log") $(grep -E '^ +[0-9]+ (passing|failing|pending)' "$f.log" | tr -s ' ' | tr '\n' ';')"
  # names of the failing tests: the numbered lines of the spec tree
  sed '/^ *[0-9]* passing/,$d' "$f.log" | grep -E '^ +[0-9]+\) ' | sed -E 's/^ +[0-9]+\) /   FAILED /'
done
