#!/usr/bin/env bash
# Download and verify only. Does not install software or restart Docker.
set -euo pipefail
arch=$(dpkg --print-architecture)
case "$arch" in
    amd64) sha=50cde0e1124c2f028792ca66ab6b3949730ec38768dca1ef93d669802275ddd9 ;;
    arm64) sha=b565c1ae4fbd4df4892e771edf121e4308db5b4699402b45768d00cda52ea2e9 ;;
    *) echo "Unsupported CPU: $arch" >&2; exit 1 ;;
esac
out="sysbox-ce_0.7.2.linux_$arch.deb"
if [[ -e "$out" ]]; then
    printf '%s  %s\n' "$sha" "$out" | sha256sum --check -
    exit
fi
api=https://api.github.com/repos/nestybox/sysbox/releases/tags/v0.7.2
url=$(curl --fail --silent --show-error --location --proto '=https' "$api" |
    jq -er --arg arch "$arch" '
        [.assets[] | select(.name | startswith("sysbox-ce") and endswith($arch + ".deb")) | .browser_download_url]
        | if length==1 then .[0] else error("Expected one Sysbox CE package for this CPU") end')
[[ "$url" == https://github.com/nestybox/sysbox/releases/download/v0.7.2/* ]] || exit 1
tmp=$(mktemp ./.sysbox-XXXXXX)
trap 'rm -f -- "$tmp"' EXIT
curl -fsSL --proto '=https' -o "$tmp" "$url"
printf '%s  %s\n' "$sha" "$tmp" | sha256sum --check -
chmod 0644 "$tmp"
mv -- "$tmp" "$out"
trap - EXIT
echo "$out verified."
