#!/bin/sh
# Builds the local images: the forked web-ui, then the all-in-one image with that
# web-ui spliced in place of the upstream prebuilt one.
# Layout expected: <project>/self-hosted (this repo) and <project>/web-ui (the fork).
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
docker build -t web-ui-custom:addons "$here/../web-ui"
sed -E 's|^FROM ghcr.io/webtor-io/web-ui:.* AS web-ui|FROM web-ui-custom:addons AS web-ui|' "$here/Dockerfile" \
  | docker build -t webtor-self-hosted:custom -f - "$here"
