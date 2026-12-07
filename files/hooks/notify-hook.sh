#!/usr/bin/env bash
# Notification (idle) and StopFailure: push to the phone through `notify`.
in=$(cat)
case "${1:-}" in
  idle) notify "Claude is waiting" "$(jq -r '.message // "Waiting for your input"' <<<"$in")" 3 hourglass ;;
  failure) notify "Claude stopped: $(jq -r '.error // "error"' <<<"$in")" "$(jq -r '.error_details // ""' <<<"$in" | head -c 300)" 4 warning ;;
esac >/dev/null 2>&1
exit 0
