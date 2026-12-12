#!/usr/bin/env bash
# Prints the VM's IPv4. Tries the Proxmox guest agent first, then falls back to
# finding the VM's MAC in the runner's ARP table (works before the agent exists).
# Env: PVE_API_URL PVE_TOKEN PVE_NODE VMID MAC
set -uo pipefail

from_agent() {
  curl -fsSk -H "Authorization: PVEAPIToken=${PVE_TOKEN}" \
    "${PVE_API_URL%/}/api2/json/nodes/${PVE_NODE}/qemu/${VMID}/agent/network-get-interfaces" 2>/dev/null |
    python3 -c '
import sys, json
try:
    ifs = json.load(sys.stdin)["data"]["result"]
except Exception:
    sys.exit()
for i in ifs:
    if i["name"] == "lo" or i["name"].startswith(("docker", "br-", "veth")):
        continue
    for a in i.get("ip-addresses", []):
        if a["ip-address-type"] == "ipv4":
            print(a["ip-address"]); sys.exit()
'
}

# ponytail: assumes the runner is on the VM's L2 segment; sweeps its own /24 at most.
from_arp() {
  local mac cidr
  mac=$(tr 'A-Z' 'a-z' <<<"$MAC")
  cidr=$(ip -4 -o addr show dev "$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<NF;i++) if($i=="dev") print $(i+1)}' | head -1)" | awk '{print $4}' | head -1)
  python3 - "$cidr" <<'PY' | xargs -P 100 -I{} ping -c1 -W1 -q {} >/dev/null 2>&1
import sys, ipaddress
n = ipaddress.ip_interface(sys.argv[1])
net = n.network if n.network.prefixlen >= 24 else ipaddress.ip_network(f"{n.ip}/24", strict=False)
print("\n".join(str(h) for h in net.hosts()))
PY
  ip neigh show | awk -v m="$mac" 'tolower($5)==m && $1 !~ /:/ {print $1; exit}'
}

for _ in $(seq 1 "${TRIES:-18}"); do
  ip=$(from_agent); [[ -n "$ip" ]] || ip=$(from_arp)
  [[ -n "$ip" ]] && { echo "$ip"; exit 0; }
  sleep 10
done
echo "Could not find the VM IP (guest agent or ARP). Is the Ubuntu install finished and the VM running? Or set VM_HOST." >&2
exit 1
