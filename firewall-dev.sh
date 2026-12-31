#!/usr/bin/env bash
# Keep the pi-dev containers off the home network and this PC, leaving the
# internet, DNS and llama-server reachable. Only affects the br-pi-dev bridge.
#
#   sudo ./firewall-dev.sh          apply (needed once after each boot)
#   sudo ./firewall-dev.sh remove   undo
set -euo pipefail

BRIDGE=br-pi-dev
LLAMA_ADDR=172.17.0.1
LLAMA_PORT=8181
MARKER=/run/pi-dev-firewall

[[ $EUID -eq 0 ]] || { echo "Run this with sudo." >&2; exit 1; }

remove_chain() { # PARENT CHAIN
  while iptables -w -D "$1" -i "$BRIDGE" -j "$2" 2>/dev/null; do :; done
  iptables -w -F "$2" 2>/dev/null || true
  iptables -w -X "$2" 2>/dev/null || true
}

rm -f "$MARKER"
remove_chain DOCKER-USER PI-DEV-FWD
remove_chain INPUT PI-DEV-IN
while ip6tables -w -D INPUT -i "$BRIDGE" -j DROP 2>/dev/null; do :; done

if [[ "${1:-}" == remove ]]; then
  echo "pi-dev firewall removed."
  exit 0
fi

# Traffic passing through this PC: to the internet or the home network.
iptables -w -N PI-DEV-FWD
iptables -w -A PI-DEV-FWD -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
# Traffic to this PC itself.
iptables -w -N PI-DEV-IN
iptables -w -A PI-DEV-IN -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -w -A PI-DEV-IN -d "$LLAMA_ADDR" -p tcp --dport "$LLAMA_PORT" -j ACCEPT

# The DNS server is usually on the home network, so allow just its DNS port.
while read -r server; do
  for proto in udp tcp; do
    iptables -w -A PI-DEV-FWD -d "$server" -p "$proto" --dport 53 -j RETURN
    iptables -w -A PI-DEV-IN -d "$server" -p "$proto" --dport 53 -j ACCEPT
  done
done < <(awk '$1 == "nameserver" && $2 ~ /^[0-9.]+$/ && $2 !~ /^127\./ { print $2 }' /etc/resolv.conf)

for range in 10.0.0.0/8 100.64.0.0/10 169.254.0.0/16 172.16.0.0/12 192.168.0.0/16 224.0.0.0/4; do
  iptables -w -A PI-DEV-FWD -d "$range" -j REJECT
done
iptables -w -A PI-DEV-FWD -j RETURN
iptables -w -A PI-DEV-IN -j REJECT

iptables -w -I DOCKER-USER -i "$BRIDGE" -j PI-DEV-FWD
iptables -w -I INPUT -i "$BRIDGE" -j PI-DEV-IN
ip6tables -w -I INPUT -i "$BRIDGE" -j DROP

touch "$MARKER"
echo "pi-dev firewall applied."
