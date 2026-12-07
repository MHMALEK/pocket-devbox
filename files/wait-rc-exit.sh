#!/bin/sh
# Wait up to 15 s for a stopped Remote Control server to exit.
i=0
while [ "$i" -lt 15 ]; do
  pgrep -f "[c]laude remote-control" >/dev/null || exit 0
  i=$((i + 1))
  sleep 1
done
exit 0
