#!/usr/bin/env bash
set -e

usage() {
  echo "Usage: $0 [--no-inet] PROJECT_DIR [SESSION_ID]"
  exit 1
}

NO_INET=0
POSITIONAL=()
for arg in "$@"; do
  case "$arg" in
    --no-inet) NO_INET=1 ;;
    -*) usage ;;
    *) POSITIONAL+=("$arg") ;;
  esac
done

PROJECT_DIR="${POSITIONAL[0]:-}"
SESSION_ID="${POSITIONAL[1]:-}"

if [[ -z "$PROJECT_DIR" ]]; then
  usage
fi

PI_ARGS=()

if [[ -n "$SESSION_ID" ]]; then
  PI_ARGS+=(--session "$SESSION_ID")
fi

EXTRA_MOUNTS=()
while IFS= read -r link; do
  raw="$(readlink "$link")"
  if [[ "$raw" = /* ]]; then
    target="$raw"
  else
    target="$(cd "$(dirname "$link")" && pwd)/$raw"
  fi
  if [[ ! -e "$target" ]]; then
    echo "warning: symlink target missing on host: $link -> $raw" >&2
    continue
  fi
  case "$target" in
    "$PROJECT_DIR"/*) ;;  # already covered by the project mount
    *) EXTRA_MOUNTS+=(-v "$target:$target") ;;
  esac
done < <(find "$PROJECT_DIR" -type l)

NETWORK_ARGS=(--network pi-isolated --add-host=host.docker.internal:host-gateway)
if [[ $NO_INET -eq 1 ]]; then
  source "$(dirname "$(realpath "$0")")/no-inet.sh"
  setup_no_inet pi-sandbox:latest
  NETWORK_ARGS=("${NO_INET_ARGS[@]}")
fi

docker run -it --rm \
  --name pi-sandbox \
  "${NETWORK_ARGS[@]}" \
  --security-opt=no-new-privileges \
  --user "$(id -u):$(id -g)" \
  -e HOME=/workspace \
  -v /home/cpai/ai/pi-sandbox/.pi:/workspace/.pi \
  -v /home/cpai/ai/pi-sandbox:/workspace/pi-sandbox \
  -v "$PROJECT_DIR":/workspace/"$(basename "$PROJECT_DIR")" \
  "${EXTRA_MOUNTS[@]}" \
  -w /workspace \
  pi-sandbox:latest \
  "${PI_ARGS[@]}"
