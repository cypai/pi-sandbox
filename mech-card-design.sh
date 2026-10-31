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
  -v /home/cpai/cgit/mech-card-design/:/workspace/mech-card-design \
  -w /workspace \
  pi-sandbox:latest
