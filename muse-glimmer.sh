#!/usr/bin/env bash

llama-server --host 172.17.0.1 --port 8181 \
  -ngl all \
  --flash-attn on \
  --jinja \
  --ctx-size 500000 \
  --n-predict 32768 \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --spec-type draft-dflash2 \
  --spec-draft-n-max 15 \
  -m /ssdtb/cpai/ai/models/llama/Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf \
  -md /ssdtb/cpai/ai/models/llama/dflash-Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf
