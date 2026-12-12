#!/usr/bin/env bash
# Optional installer for a fresh, dedicated Ubuntu 24.04 host. Run as root.
set -euo pipefail
cd -- "$(dirname -- "$0")"
die() { echo "$*" >&2; exit 1; }
[[ $EUID -eq 0 && ! -d /etc/pve && -d /run/systemd/system ]] ||
    die 'Run as root inside a dedicated Ubuntu worker. Do not run on the Proxmox node.'
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || die 'This helper targets Ubuntu 24.04.'
dpkg --compare-versions "$(uname -r | cut -d- -f1)" ge 6.8 || die 'Use a current kernel, at least 6.8.'
if [[ $(systemd-detect-virt -c || true) == lxc ]]; then
    [[ -c /dev/fuse ]] || die 'No /dev/fuse inside the LXC. Review the host guide.'
    for f in /proc/self/uid_map /proc/self/gid_map; do
        awk '$1 == 0 && $2 > 0 {mapped=1} $1+$3 > 65536 {extra=1} END{exit !(mapped && extra)}' "$f" ||
            die "Expected an unprivileged LXC with additional mapped IDs in $f. See the host guide."
    done
fi
if command -v docker >/dev/null; then
    docker info >/dev/null || die 'Start the existing local Docker daemon first.'
    [[ -z $(docker ps -aq) ]] || die 'Use the manual instructions on hosts that already run containers.'
fi
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl jq openssh-client iptables kmod uidmap
if ! command -v docker >/dev/null; then
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL --retry 3 https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod 0644 /etc/apt/keyrings/docker.asc
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" > /etc/apt/sources.list.d/agent-docker.list
    apt-get update
    apt-get install -y --no-install-recommends docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi
systemctl enable --now docker.service
docker compose version
if ! dpkg-query -W -f='${Status}' sysbox-ce 2>/dev/null | grep -q 'install ok installed'; then
    bash download-sysbox.sh
    apt-get install -y "./sysbox-ce_0.7.2.linux_$(dpkg --print-architecture).deb"
fi
ver=$(dpkg-query -W -f='${Version}' sysbox-ce)
dpkg --compare-versions "$ver" ge 0.7.2 || die "Update Sysbox CE first ($ver)."
systemctl enable --now sysbox.service
bash ../deploy.sh doctor
