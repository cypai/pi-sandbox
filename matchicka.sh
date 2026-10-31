#!/usr/bin/env bash

docker run -it --rm \
  --name pi-sandbox \
  --read-only \
  --network pi-isolated \
  --security-opt=no-new-privileges \
  --add-host=host.docker.internal:host-gateway \
  --user "$(id -u):$(id -g)" \
  -e HOME=/workspace \
  -v /home/cpai/cgit/pi-sandbox/.pi:/workspace/.pi \
  -v /home/cpai/cgit/matchicka:/workspace/matchicka \
  -v /home/cpai/.cargo:/workspace/.cargo:ro \
  -v /home/cpai/work/godot-rust-docs:/workspace/godot-rust-docs:ro \
  -v /home/cpai/work/godot-docs:/workspace/godot-docs:ro \
  -w /workspace \
  pi-sandbox:latest
