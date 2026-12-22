#!/usr/bin/env bash
# provision.sh — runs ON THE HOST. Copies remote-provision.sh (and the
# fieldlinkd source it compiles) into the VM and runs it there.
set -euo pipefail
cd "$(dirname "$0")/.."

KEY="keys/ctfbuilder_ed25519"
PORT=2212
HOST="ctfbuilder@127.0.0.1"
SSH_OPTS=(-i "$KEY" -p "$PORT" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/dev/null -o ConnectTimeout=60)

echo "== Waiting for SSH =="
for i in $(seq 1 90); do
  if ssh "${SSH_OPTS[@]}" "$HOST" 'echo ok' >/dev/null 2>&1; then
    echo "SSH is up."
    break
  fi
  sleep 10
  [ "$i" -eq 90 ] && { echo "VM never came up over SSH after 15 minutes." >&2; exit 1; }
done

echo "== Waiting for cloud-init to fully finish =="
ssh "${SSH_OPTS[@]}" "$HOST" 'sudo cloud-init status --wait'

RELEASE_SECRET=$(cat ../organizer/release-secret.txt)

echo "== Copying app/ + app.py + generate_flags.py + remote-provision.sh =="
SCP_OPTS=(-i "$KEY" -P "$PORT" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/dev/null)
scp "${SCP_OPTS[@]}" -r ../app "$HOST:/tmp/app"
scp "${SCP_OPTS[@]}" ../docker/app.py ../flags/generate_flags.py scripts/remote-provision.sh "$HOST:/tmp/"
if [ -d ../docker/sandbox ]; then
  scp "${SCP_OPTS[@]}" -r ../docker/sandbox "$HOST:/tmp/sandbox"
fi

echo "== Running remote-provision.sh =="
# RELEASE_SECRET is passed over the SSH session's environment only --
# never written into remote-provision.sh itself (that file is public).
ssh "${SSH_OPTS[@]}" "$HOST" "RELEASE_SECRET='$RELEASE_SECRET' bash /tmp/remote-provision.sh"

echo "Done. Next: ./scripts/verify.sh"
