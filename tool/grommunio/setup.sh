#!/usr/bin/env bash
# Starts a local grommunio server (an open-source, EWS-compatible mail server)
# for the integration tests, with two mailboxes: alice@ews.test and
# bob@ews.test (password Passw0rd!). See README.md.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${GROMMUNIO_DIR:-$HERE/.gromox-container}"
REV=c762a9c3bfe5d2b1494b752b224bb6a296875308
PASSWORD='Passw0rd!'

if [ ! -d "$WORK/.git" ]; then
  git clone https://github.com/grommunio/gromox-container.git "$WORK"
  git -C "$WORK" checkout --quiet "$REV"
  git -C "$WORK" apply "$HERE/gromox-container.patch"
fi
cp "$HERE/compose.override.yml" "$HERE/var.local.env" "$WORK/"

cd "$WORK"
docker compose up -d --build gromox-db gromox-core

echo "Waiting for gromox-core to become healthy..."
until [ "$(docker inspect -f '{{.State.Health.Status}}' gromox-core 2>/dev/null)" = healthy ]; do
  sleep 5
done

admin() { docker exec gromox-core grommunio-admin "$@"; }
admin domain list | grep -q ews.test || admin domain create -u 10 ews.test
for user in alice bob; do
  if ! admin user list | grep -q "$user@ews.test"; then
    admin user create --chat false "$user@ews.test"
  fi
  admin passwd --password "$PASSWORD" "$user@ews.test"
done

cat <<MSG

grommunio is ready: https://localhost:8443/EWS/Exchange.asmx
Run an integration test with:

  EWS_URL=https://localhost:8443/EWS/Exchange.asmx EWS_ACCEPT_ANY_CERT=1 \\
  USER_NAME=alice@ews.test USER_PASSWORD='$PASSWORD' \\
  USER_NAME_SECONDARY=bob@ews.test USER_PASSWORD_SECONDARY='$PASSWORD' \\
  dart test test/test_streaming.dart
MSG
