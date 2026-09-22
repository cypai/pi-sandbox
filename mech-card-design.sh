#!/usr/bin/env bash

docker run -it --rm \
  --name pi-sandbox \
  --read-only \
  --network pi-isolated \
  --security-opt=no-new-privileges \
  --add-host=host.docker.internal:host-gateway \
  -v /home/cpai/cgit/pi-sandbox/.pi:/root/.pi \
  -v /home/cpai/cgit/mech-card-design:/workspace \
  -w /workspace \
  pi-sandbox:latest
