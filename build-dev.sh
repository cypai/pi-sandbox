#!/usr/bin/env bash
# Build the pi-sandbox-dev image. Extra arguments go to docker build, e.g.
#   ./build-dev.sh --build-arg PI_VERSION=1.13.0
set -euo pipefail

cd "$(dirname "$(realpath "$0")")"

docker build \
  -f Dockerfile.dev \
  -t pi-sandbox-dev:latest \
  --build-arg UID="$(id -u)" \
  --build-arg GID="$(id -g)" \
  --build-arg CARGO_HOME_PATH="$HOME/.cargo" \
  "$@" \
  .
