#!/usr/bin/env bash

docker run -it --rm \
  --name pi-sandbox \
  --read-only \
  --network pi-isolated \
  --security-opt=no-new-privileges \
  --add-host=host.docker.internal:host-gateway \
  -v /home/cpai/cgit/pi-sandbox/.pi:/root/.pi \
  -v /home/cpai/cgit/matchicka:/workspace \
  -v /home/cpai/.cargo:/root/.cargo:ro \
  -v /home/cpai/work/godot-rust-docs:/godot-rust-docs:ro \
  -v /home/cpai/work/godot-docs:/godot-docs:ro \
  -w /workspace \
  pi-sandbox:latest
