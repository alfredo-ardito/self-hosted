#!/usr/bin/env bash
# Back up persist/ to a dated, unencrypted .tar.gz (mode 600).
# Usage: ./scripts/backup.sh [--full] [destination-dir]   (default: ~/webtor-backups)
# By default the downloaded torrent data (persist/data, tens of GB, fetched
# again on demand) is left out: the backup is the database, the secrets, the
# posters and the rest, a few MB. --full packs everything.
# The containers are stopped during the copy so the database is consistent,
# and started again afterwards, even if the copy fails.
# The archive contains secrets: keep it private.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
full=0
if [ "${1:-}" = "--full" ]; then full=1; shift; fi
dest="${1:-$HOME/webtor-backups}"
suffix=""; [ "$full" = 1 ] && suffix="-full"
out="$dest/persist$suffix-$(date +%Y%m%d-%H%M).tar.gz"
excludes=(); [ "$full" = 1 ] || excludes=(--exclude='./data/*')

[ -d "$root/persist" ] || { echo "no persist/ in $root" >&2; exit 1; }
mkdir -p "$dest"; chmod 700 "$dest"

cd "$root"
trap 'docker compose up -d >/dev/null' EXIT
docker compose stop

umask 077
# Read through Docker as root: the database folder belongs to the postgres
# user (uid 70, mode 700) and a normal user cannot read it.
image="$(docker compose images webtor -q 2>/dev/null | head -1)"
image="${image:-webtor-self-hosted:custom}"
if ! docker run --rm --entrypoint tar -v "$root/persist:/p:ro" "$image" czf - "${excludes[@]}" -C /p . > "$out"; then
  rm -f "$out"; echo "backup failed" >&2; exit 1
fi
gzip -t "$out"
chmod 600 "$out"
echo "Backup: $out ($(du -h "$out" | cut -f1))$([ "$full" = 1 ] || echo ', without persist/data')"
echo "Restore: docker compose down; mv persist persist.old; mkdir persist; tar xzf '$out' -C persist; docker compose up -d"
