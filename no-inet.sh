# Sourced by the start scripts to implement --no-inet.
#
# The container joins an internal docker network, which has no route to the
# internet, the home network or this PC. The only other thing on that network is
# a small forwarder container that answers as host.docker.internal and passes
# port 8181 on to llama-server. It is shared by all --no-inet sessions and keeps
# running until the next reboot. To remove both:
#
#   docker rm -f pi-no-inet-llama; docker network rm pi-no-inet

NO_INET_NETWORK=pi-no-inet
NO_INET_FORWARDER=pi-no-inet-llama

# Sets NO_INET_ARGS to the docker run arguments to use instead of the usual
# --network and --add-host. IMAGE is only used for its node.
setup_no_inet() { # IMAGE
  if ! docker network inspect "$NO_INET_NETWORK" >/dev/null 2>&1; then
    # "isolated" keeps this PC from getting an address on the network.
    docker network create --internal \
      -o com.docker.network.bridge.gateway_mode_ipv4=isolated \
      "$NO_INET_NETWORK" >/dev/null || return 1
  fi
  if [[ "$(docker network inspect -f '{{.Internal}}' "$NO_INET_NETWORK")" != true ]]; then
    echo "error: docker network $NO_INET_NETWORK is not internal, so it does not block the internet." >&2
    echo "Remove it with: docker network rm $NO_INET_NETWORK" >&2
    return 1
  fi

  if [[ "$(docker container inspect -f '{{.State.Running}}' "$NO_INET_FORWARDER" 2>/dev/null)" != true ]]; then
    docker rm -f "$NO_INET_FORWARDER" >/dev/null 2>&1 || true
    docker create --rm --init \
      --name "$NO_INET_FORWARDER" \
      --read-only \
      --cap-drop=ALL \
      --security-opt=no-new-privileges \
      --sysctl net.ipv4.ip_forward=0 \
      --user 65534:65534 \
      --network bridge \
      --add-host=host.docker.internal:host-gateway \
      --entrypoint node \
      "$1" -e '
        const net = require("net");
        net.createServer({ allowHalfOpen: true }, (client) => {
          const llama = net.connect({ host: "host.docker.internal", port: 8181, allowHalfOpen: true });
          client.on("error", () => llama.destroy()).on("close", () => llama.destroy());
          llama.on("error", () => client.destroy()).on("close", () => client.destroy());
          client.pipe(llama).pipe(client);
        }).listen(8181);
      ' >/dev/null || return 1
    docker network connect --alias host.docker.internal \
      "$NO_INET_NETWORK" "$NO_INET_FORWARDER" || return 1
    docker start "$NO_INET_FORWARDER" >/dev/null || return 1
  fi

  NO_INET_ARGS=(--network "$NO_INET_NETWORK" -e PI_OFFLINE=1)
}
