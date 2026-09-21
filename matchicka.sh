#!/usr/bin/env bash

docker run -it --rm \
  --name pi-sandbox \
  --read-only \
  --security-opt=no-new-privileges \
  --add-host=host.docker.internal:host-gateway \
  -v /home/cpai/cgit/matchicka:/workspace \
  -v /home/cpai/cgit/pi-sandbox/.pi:/root/.pi \
  -w /workspace \
  pi-sandbox:latest
