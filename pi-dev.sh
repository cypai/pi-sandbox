#!/usr/bin/env bash
# Run pi on one project in the development sandbox. See readme.
set -euo pipefail

SANDBOX_DIR="$(dirname "$(realpath "$0")")"
CONFIG="$SANDBOX_DIR/projects.conf"
IMAGE=pi-sandbox-dev:latest
NETWORK=pi-dev
FIREWALL_MARKER=/run/pi-dev-firewall

usage() {
  cat <<EOF
Usage: $(basename "$0") [--no-inet | --allow-lan] [-m DIR]... PROJECT [SESSION_ID] [-- PI_ARGS...]
       $(basename "$0") [--no-inet | --allow-lan] [-m DIR]... --shell PROJECT [-- COMMAND...]

  PROJECT      directory, or the name of a [project directory] in projects.conf
  -m DIR       also mount DIR read-only (repeatable)
  --shell      open bash (or run COMMAND) in the sandbox instead of pi
  --no-inet    no internet or home network, only llama-server; does not need
               firewall-dev.sh (projects.conf may set this as the default)
  --allow-lan  start even if firewall-dev.sh has not been run since boot;
               overrides a project's no-inet default
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

SHELL_MODE=0
ALLOW_LAN=0
NO_INET=0
POSITIONAL=()
EXTRA_ARGS=()
MANUAL_MOUNTS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --shell) SHELL_MODE=1 ;;
    --allow-lan) ALLOW_LAN=1 ;;
    --no-inet) NO_INET=1 ;;
    -m)
      [[ $# -ge 2 ]] || die "-m requires a directory"
      MANUAL_MOUNTS+=("$2")
      shift
      ;;
    -h | --help) usage; exit 0 ;;
    --) shift; EXTRA_ARGS=("$@"); break ;;
    -*) usage >&2; exit 1 ;;
    *) POSITIONAL+=("$1") ;;
  esac
  shift
done

if [[ ${#POSITIONAL[@]} -lt 1 || ${#POSITIONAL[@]} -gt 2 ]]; then
  usage >&2
  exit 1
fi

# The project keeps its host path inside the container. Symlinks in that path
# are kept as written, but the safety checks look at where it really is.
#
# A name with no slash is the last component of a [project directory] in
# projects.conf. The same name on two projects is an error.
PROJECT_ARG="${POSITIONAL[0]}"
if [[ "$PROJECT_ARG" != */* && "$PROJECT_ARG" != . && "$PROJECT_ARG" != .. ]]; then
  abbrev_matches=()
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" == \[*\] ]] || continue
    section="${line:1:-1}"
    [[ "$(basename "$section")" == "$PROJECT_ARG" ]] || continue
    abbrev_matches+=("$section")
  done < "$CONFIG"
  if [[ ${#abbrev_matches[@]} -gt 1 ]]; then
    die "abbreviation '$PROJECT_ARG' matches more than one project in projects.conf:
$(printf '  %s\n' "${abbrev_matches[@]}")"
  elif [[ ${#abbrev_matches[@]} -eq 1 ]]; then
    PROJECT_ARG="${abbrev_matches[0]}"
  fi
fi
PROJECT="$(realpath -s "$PROJECT_ARG")"
SESSION_ID="${POSITIONAL[1]:-}"
[[ -d "$PROJECT" ]] || die "not a directory: $PROJECT"
PROJECT_REAL="$(realpath "$PROJECT")"

for protected in "$HOME" "$SANDBOX_DIR"; do
  protected="$(realpath "$protected")"
  if [[ "$PROJECT_REAL" == / || "$protected/" == "$PROJECT_REAL"/* ]]; then
    die "refusing to make $PROJECT writable: it contains $protected"
  fi
done
if [[ "$PROJECT_REAL/" == "$SANDBOX_DIR"/* ]]; then
  die "refusing to make part of the sandbox's own configuration writable"
fi

MOUNTS=()
add_mount() { # SOURCE DESTINATION [ro]
  [[ "$1$2" != *,* ]] || die "paths containing commas are not supported: $1"
  MOUNTS+=(--mount "type=bind,src=$1,dst=$2${3:+,readonly}")
}

add_mount "$PROJECT_REAL" "$PROJECT"

# Git runs hooks and some config settings as commands on the host. .git is its
# own mount so that it can't be renamed and replaced.
if [[ -d "$PROJECT/.git" && ! -L "$PROJECT/.git" ]]; then
  mkdir -p "$PROJECT/.git/hooks"
  add_mount "$PROJECT_REAL/.git" "$PROJECT/.git"
  add_mount "$PROJECT_REAL/.git/hooks" "$PROJECT/.git/hooks" ro
  add_mount "$PROJECT_REAL/.git/config" "$PROJECT/.git/config" ro
else
  echo "warning: no .git directory in $PROJECT; git may not work in the sandbox" >&2
fi

# Hide secrets.
while IFS= read -r -d '' file; do
  add_mount /dev/null "$PROJECT/${file#"$PROJECT_REAL"/}" ro
  echo "hidden from pi: ${file#"$PROJECT_REAL"/}" >&2
done < <(find "$PROJECT_REAL" -maxdepth 4 \
  \( -name .git -o -name node_modules -o -name target -o -name venv -o -name .venv \) -prune -o \
  -type f \( -name .envrc -o -name .env -o -name '.env.*' \) \
  ! -name '*.example' ! -name '*.sample' -print0)

# Extra read-only directories and per-project defaults from projects.conf.
in_section=0
CONFIG_NO_INET=0
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  if [[ "$line" == \[*\] ]]; then
    section="${line:1:-1}"
    in_section=0
    [[ "$(realpath -m "$section")" == "$PROJECT_REAL" ]] && in_section=1
  else
    case "$line" in
      no-inet)
        [[ $in_section -eq 1 ]] && CONFIG_NO_INET=1
        ;;
      /*)
        if [[ $in_section -eq 1 ]]; then
          [[ -e "$line" ]] || die "projects.conf: $line does not exist"
          add_mount "$(realpath "$line")" "$line" ro
        fi
        ;;
      *) die "projects.conf: unknown setting: $line" ;;
    esac
  fi
done < "$CONFIG"

# --allow-lan opts back into internet; --no-inet on the command line still wins.
if [[ $NO_INET -eq 0 && $ALLOW_LAN -eq 0 ]]; then
  NO_INET=$CONFIG_NO_INET
fi

# Extra read-only directories from -m.
for path in "${MANUAL_MOUNTS[@]}"; do
  [[ -e "$path" ]] || die "-m: $path does not exist"
  add_mount "$(realpath "$path")" "$(realpath -s "$path")" ro
done

if [[ $NO_INET -eq 1 ]]; then
  source "$SANDBOX_DIR/no-inet.sh"
  setup_no_inet "$IMAGE"
  NETWORK_ARGS=("${NO_INET_ARGS[@]}")
else
  if [[ ! -e "$FIREWALL_MARKER" && $ALLOW_LAN -eq 0 ]]; then
    die "the home network is not blocked yet. Run this once after each boot:
  sudo $SANDBOX_DIR/firewall-dev.sh
or pass --allow-lan to start without it, or --no-inet to block the internet too."
  fi

  if ! docker network inspect "$NETWORK" >/dev/null 2>&1; then
    docker network create \
      --subnet 172.31.250.0/24 \
      -o com.docker.network.bridge.name=br-pi-dev \
      -o com.docker.network.bridge.enable_icc=false \
      "$NETWORK" >/dev/null
  fi
  NETWORK_ARGS=(--network "$NETWORK" --add-host=host.docker.internal:host-gateway)
fi

TTY=(-i)
[[ -t 0 && -t 1 ]] && TTY=(-it)

if [[ $SHELL_MODE -eq 1 ]]; then
  ENTRYPOINT=(--entrypoint "${EXTRA_ARGS[0]:-bash}")
  COMMAND=("${EXTRA_ARGS[@]:1}")
else
  ENTRYPOINT=()
  # --approve loads the project's own skills. It grants nothing beyond the sandbox.
  COMMAND=(--approve --append-system-prompt /opt/pi-dev/environment.md)
  # environment.md says that there is internet access.
  [[ $NO_INET -eq 1 ]] && COMMAND+=(--append-system-prompt "Exception for this session: there is no internet access. Downloads and web requests will fail, so use only what is already installed or cached (cargo, gradle, uv and npm have offline options). If something is missing, tell the user what you need.")
  [[ -n "$SESSION_ID" ]] && COMMAND+=(--session "$SESSION_ID")
  COMMAND+=("${EXTRA_ARGS[@]}")
fi

NAME="$(basename "$PROJECT" | tr -c 'a-zA-Z0-9_.\n-' '-')"

exec docker run --rm --init "${TTY[@]}" \
  --name "pi-dev-$NAME-$$" \
  --read-only \
  --cap-drop=ALL \
  --security-opt=no-new-privileges \
  --pids-limit=4096 \
  "${NETWORK_ARGS[@]}" \
  --user "$(id -u):$(id -g)" \
  -e TERM="${TERM:-xterm-256color}" \
  -e COLORTERM="${COLORTERM:-}" \
  --tmpfs "/home/pi:exec,mode=0700,uid=$(id -u),gid=$(id -g)" \
  --mount type=volume,dst=/tmp \
  --mount type=volume,src=pi-dev-cache,dst=/cache \
  --mount "type=volume,src=pi-dev-cargo,dst=$HOME/.cargo" \
  --mount "type=bind,src=$SANDBOX_DIR/.pi/agent,dst=/home/pi/.pi/agent" \
  "${MOUNTS[@]}" \
  -w "$PROJECT" \
  "${ENTRYPOINT[@]}" \
  "$IMAGE" \
  "${COMMAND[@]}"
