#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
for script in deploy.sh scripts/*.sh host/*.sh; do bash -n "$script"; done
sh -n image/prepare-ssh.sh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp deploy.sh compose*.yaml "$tmp/"
ssh-keygen -q -t ed25519 -N '' -f "$tmp/example"
(
    cd "$tmp"
    if printf 'invalid\n' | ./deploy.sh configure >/dev/null 2>&1; then exit 1; fi
    test ! -f config/authorized_keys
    ./deploy.sh configure < example.pub
    cmp config/authorized_keys example.pub
    test "$(stat -c %a config)" = 700
    ./deploy.sh configure </dev/null
    test "$(find config -type f | wc -l)" -eq 1
    docker compose -f compose.yaml -f compose.override.yaml config --format json >local.json
    jq -e '
      .services["agent-sandbox"] as $w |
      (.services|length)==1 and
      ($w.runtime == "sysbox-runc") and ($w.privileged != true)
      and (($w.secrets // []) | length == 0)
      and all($w.volumes[]; (.target | test("docker\\.sock|podman\\.sock|^/run/secrets") | not))
      and any($w.volumes[]; .target=="/etc/agent-access/authorized_keys" and .read_only==true)
      and ($w.ports|length)==1 and $w.ports[0].host_ip=="127.0.0.1"
      and $w.ports[0].target==22' local.json >/dev/null
    printf 'services:\n  agent-sandbox:\n    environment:\n      CUSTOM_TOOL: example\n' >config/compose.yaml
    docker compose -f compose.yaml -f config/compose.yaml config --format json | jq -e '
      .services["agent-sandbox"] | ((.ports // []) | length)==0 and .environment.CUSTOM_TOOL=="example"' >/dev/null
)
OUT_DIR="$tmp/dist" bash scripts/bundle.sh "ghcr.io/example/demo@sha256:$(printf 'a%.0s' {1..64})"
(cd "$tmp/dist" && sha256sum -c SHA256SUMS)
tar -C "$tmp" -xzf "$tmp/dist/agent-ssh-devbox.tar.gz"
pkg="$tmp/agent-ssh-devbox"
test "$(find "$pkg" -type f | wc -l)" -eq 4
test ! -e "$pkg/config"
test ! -e "$pkg/Dockerfile"
grep -q 'image: ghcr.io/example/demo@sha256:' "$pkg/compose.yaml"
echo 'Default SSH deployment, custom overlay and release checks passed.'
