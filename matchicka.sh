#!/usr/bin/env bash

NETWORK_ARGS=(--network pi-isolated --add-host=host.docker.internal:host-gateway)
if [[ "$1" == --no-inet ]]; then
  source "$(dirname "$(realpath "$0")")/no-inet.sh" || exit 1
  setup_no_inet pi-sandbox:latest || exit 1
  NETWORK_ARGS=("${NO_INET_ARGS[@]}")
elif [[ $# -gt 0 ]]; then
  echo "Usage: $0 [--no-inet]" >&2
  exit 1
fi

docker run -it --rm \
  --name pi-sandbox \
  --read-only \
  "${NETWORK_ARGS[@]}" \
  --security-opt=no-new-privileges \
  --user "$(id -u):$(id -g)" \
  -e HOME=/workspace \
  -v /home/cpai/cgit/pi-sandbox/.pi:/workspace/.pi \
  -v /home/cpai/cgit/matchicka:/workspace/matchicka \
  -v /home/cpai/.cargo:/workspace/.cargo:ro \
  -v /home/cpai/work/godot-rust-docs:/workspace/godot-rust-docs:ro \
  -v /home/cpai/work/godot-docs:/workspace/godot-docs:ro \
  -w /workspace \
  pi-sandbox:latest
