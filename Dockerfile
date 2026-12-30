FROM node:24-bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    curl \
    iproute2 \
    git \
    ripgrep \
    python3 \
    python3-pil \
    imagemagick \
    openjdk-17-jdk-headless \
  && rm -rf /var/lib/apt/lists/*

ARG PI_VERSION=latest

RUN npm install -g --ignore-scripts \
    @earendil-works/pi-coding-agent@${PI_VERSION}

WORKDIR /workspace
ENTRYPOINT ["pi"]
