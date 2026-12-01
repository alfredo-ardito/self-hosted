#!/usr/bin/env bash
# Back up persist/ to a dated, unencrypted .tar.gz (mode 600).
# Usage: ./scripts/backup.sh [destination-dir]   (default: ~/webtor-backups)
# The containers are stopped during the copy so the database is consistent,
# and started again afterwards, even if the copy fails.
# The archive contains secrets: keep it private.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:-$HOME/webtor-backups}"
out="$dest/persist-$(date +%Y%m%d-%H%M).tar.gz"

[ -d "$root/persist" ] || { echo "no persist/ in $root" >&2; exit 1; }
mkdir -p "$dest"; chmod 700 "$dest"

cd "$root"
trap 'docker compose up -d >/dev/null' EXIT
docker compose stop

umask 077
if ! tar czf "$out" -C "$root/persist" . ; then
  rm -f "$out"; echo "backup failed" >&2; exit 1
fi
gzip -t "$out"
chmod 600 "$out"
echo "Backup: $out ($(du -h "$out" | cut -f1))"
echo "Restore: docker compose down; mv persist persist.old; mkdir persist; tar xzf '$out' -C persist; docker compose up -d"
