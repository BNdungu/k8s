#!/usr/bin/env bash
# Sync this directory to the test server.
#
#   ./rsy.sh              sync to the default server
#   ./rsy.sh k82          sync to another host from ~/.ssh/config
#   ./rsy.sh -n           dry run: show what would change, copy nothing
#   ./rsy.sh -d           also delete remote files that no longer exist here
#   ./rsy.sh -a           sync, then run `kubectl apply -f .` on the server
#
# Defaults can also be overridden with env vars: K8S_HOST, K8S_DIR.

set -euo pipefail

HOST="${K8S_HOST:-ansible-controller}"            # ssh host (alias from ~/.ssh/config or user@ip)
REMOTE_DIR="${K8S_DIR:-projects/k8s/release-day}" # path on the server, relative to the remote home

DRY_RUN=()
DELETE=()
APPLY=0

while [ $# -gt 0 ]; do
  case "$1" in
  -n | --dry-run) DRY_RUN=(--dry-run) ;;
  -d | --delete) DELETE=(--delete) ;;
  -a | --apply) APPLY=1 ;;
  -h | --help)
    sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  -*)
    echo "unknown option: $1" >&2
    exit 1
    ;;
  *) HOST="$1" ;;
  esac
  shift
done

# Always sync the directory this script lives in, wherever it is run from.
LOCAL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> $LOCAL_DIR/  ->  $HOST:$REMOTE_DIR/"

rsync -avz --human-readable \
  "${DRY_RUN[@]}" "${DELETE[@]}" \
  --exclude '.git/' \
  --exclude 'rsy.sh' \
  --exclude '*.swp' \
  --exclude '*~' \
  "$LOCAL_DIR/" "$HOST:$REMOTE_DIR/"

if [ "$APPLY" -eq 1 ] && [ ${#DRY_RUN[@]} -eq 0 ]; then
  echo "==> kubectl apply -f $REMOTE_DIR on $HOST"
  ssh "$HOST" "kubectl apply -f '$REMOTE_DIR'"
fi

echo "==> done"
