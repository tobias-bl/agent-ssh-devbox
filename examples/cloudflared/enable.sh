#!/usr/bin/env bash
# Explicit opt-in. The core installer has no dependency on this script.
set -euo pipefail
umask 077
cd -- "$(dirname -- "$0")/../.."
fail() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# == 0 || ( $# == 1 && $1 == --rotate ) ]] || fail 'Usage: enable.sh [--rotate]'
[[ ! -L config && ! -L config/compose.yaml && ! -L config/tunnel-token ]] || fail 'Unexpected symlink in config.'
if [[ -f config/compose.yaml ]] && ! cmp -s examples/cloudflared/compose.yaml config/compose.yaml; then
    fail 'A different override is active. Review config/compose.yaml before replacing it.'
fi
bash deploy.sh configure
tmp=$(mktemp -d ./config/.new.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
if [[ ! -s config/tunnel-token || ${1:-} == --rotate ]]; then
    printf 'Cloudflare tunnel token (hidden): ' >&2
    IFS= read -rs token || fail 'Missing tunnel token.'
    printf '\n' >&2
else
    token=$(cat config/tunnel-token)
fi
token=${token%$'\r'}
[[ "$token" =~ ^[a-zA-Z0-9_+=/.-]{30,}$ ]] || fail 'Paste just the token.'
printf '%s' "$token" > "$tmp/token"
unset token
# Non-root connector must be able to read the bind-mounted file.
# Its enclosing directory on the Docker host has mode 0700.
chmod 0444 "$tmp/token"
cp examples/cloudflared/compose.yaml "$tmp/compose.yaml"
mv -f "$tmp/token" config/tunnel-token
mv -f "$tmp/compose.yaml" config/compose.yaml
bash deploy.sh
echo 'Use ssh://agent-sandbox:22 as the tunnel origin. Verify the connection from your client.'
