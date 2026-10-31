#!/usr/bin/env bash

llama-server --host 172.17.0.1 --port 8181 \
  -ngl all \
  --reasoning-effort xhigh \
  --flash-attn on \
  --ctx-size 80000 \
  --n-predict 32768 \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --spec-type draft-mtp,ngram-mod \
  --spec-draft-n-max 3 \
  --spec-ngram-mod-n-match 24 \
  --spec-ngram-mod-n-min 48 \
  --spec-ngram-mod-n-max 64 \
  -m /ssdtb/cpai/ai/models/llama/Swift-1.5-Qwen3.8-27B-Q4_K_M.gguf
