#!/usr/bin/env bash
# Allowlist deployment files. Do not copy config, build inputs or optional integrations.
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
worker=${1:?Provide ghcr.io/owner/repo@sha256:digest}
[[ $# == 1 && "$worker" =~ ^ghcr\.io/[a-z0-9._-]+/[a-z0-9._-]+@sha256:[a-f0-9]{64}$ ]]
out=${OUT_DIR:-dist}
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
pkg="$tmp/agent-ssh-devbox"
mkdir "$pkg"
cp compose.yaml compose.override.yaml deploy.sh "$pkg/"
cp docs/QUICKSTART.md "$pkg/README.md"
chmod +x "$pkg/deploy.sh"
sed -i -e "s|^    image: agent-ssh-devbox:local$|    image: $worker|" -e '/^    build: \.$/d' "$pkg/compose.yaml"
grep -Fxq "    image: $worker" "$pkg/compose.yaml"
if grep -q '^    build:' "$pkg/compose.yaml"; then exit 1; fi
tar -czf "$out/agent-ssh-devbox.tar.gz" -C "$tmp" agent-ssh-devbox
(cd "$out" && sha256sum agent-ssh-devbox.tar.gz > SHA256SUMS)
