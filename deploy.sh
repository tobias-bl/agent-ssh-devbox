#!/usr/bin/env bash
# Run in a private directory on the local Linux Docker host.
set -euo pipefail
umask 077
cd -- "$(dirname -- "$0")"
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
    cat <<'HELP'
  ./deploy.sh             Build or pull the worker and start it
  ./deploy.sh configure   Set up the public key without starting Docker
  ./deploy.sh rotate      Replace the public key and recreate the workspace container
  ./deploy.sh doctor      Verify Docker, Compose and the Sysbox runtime
  ./deploy.sh check       Check the worker and run an inner test container
  ./deploy.sh status      Show the selected Compose services
  ./deploy.sh stop        Stop services and keep containers and volumes
  ./deploy.sh down        Remove project containers and networks, keep named volumes
Set SSH_PORT to change the loopback SSH port (default 2222).
For a custom connection, add config/compose.yaml in place of the local override.
HELP
}
action=${1:-up}
case "$action" in
    --help|-h|help) usage; exit 0 ;;
    up|configure|rotate|doctor|check|status|stop|down) ;;
    *) usage >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || die 'Expected a single subcommand.'
[[ ! -L config && ! -L config/compose.yaml ]] || die 'Use a private configuration directory and regular files.'
overlay=compose.override.yaml
if [[ -f config/compose.yaml ]]; then overlay=config/compose.yaml; fi
dc=(docker compose -f compose.yaml -f "$overlay")
compose() { "${dc[@]}" "$@"; }

configure() {
    command -v ssh-keygen >/dev/null || die 'Install the OpenSSH client first.'
    mkdir -p config
    chmod 0700 config
    [[ ! -L config/authorized_keys ]] || die 'Unexpected symlink: config/authorized_keys'
    tmp=$(mktemp -d ./config/.new.XXXXXXXX)
    trap 'rm -rf -- "$tmp"' EXIT
    if [[ ! -s config/authorized_keys || "$action" == rotate ]]; then
        printf 'Paste the SSH PUBLIC key (one line): ' >&2
        IFS= read -r pub || die 'Missing public key.'
        pub=${pub%$'\r'}
        [[ "$pub" =~ ^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521))[[:space:]] ]] ||
            die 'Expected an OpenSSH public key.'
        printf '%s\n' "$pub" >"$tmp/authorized_keys"
    else
        cp config/authorized_keys "$tmp/authorized_keys"
    fi
    if grep -q 'PRIVATE KEY' "$tmp/authorized_keys"; then die 'Never supply the private key.'; fi
    ssh-keygen -lf "$tmp/authorized_keys" || die 'Invalid public key.'
    chmod 0644 "$tmp/authorized_keys"
    mv -f "$tmp/authorized_keys" config/authorized_keys
}
doctor() {
    command -v docker >/dev/null || die 'Install Docker Engine and its Compose plugin on Linux.'
    docker compose version
    [[ $(docker info --format '{{.OSType}}') == linux ]] || die 'A Linux Docker Engine is required.'
    runtimes=$(docker info --format '{{range $name, $value := .Runtimes}}{{println $name}}{{end}}')
    grep -qx sysbox-runc <<< "$runtimes" || die 'The outer Docker daemon needs sysbox-runc. See the host guide.'
    docker run --rm --network none --runtime=sysbox-runc docker.io/library/alpine:3.22 \
        sh -ec 'test "$(id -u)" = 0; cat /proc/self/uid_map' |
        awk 'NR == 1 && $1 == 0 && $2 != 0 {ok=1} END{exit !ok}' ||
        die 'Sysbox could not start a mapped container. Check the kernel, FUSE, UID/GID mappings and runtime logs.'
    echo 'Docker and the basic Sysbox probe passed.'
}
check() {
    local worker outer inner
    worker=$(compose ps -q agent-sandbox)
    [[ -n "$worker" ]] || die 'The worker is not running.'
    [[ $(docker inspect --format '{{.HostConfig.Runtime}}:{{.HostConfig.Privileged}}' "$worker") == sysbox-runc:false ]] ||
        die 'Unexpected runtime or privileged flag.'
    outer=$(docker info --format '{{.ID}}')
    inner=$(compose exec -T agent-sandbox docker info --format '{{.ID}}')
    [[ -n "$inner" && "$outer" != "$inner" ]] || die 'Check Docker daemon separation.'
    compose exec -T agent-sandbox sh -ec '
        /usr/sbin/sshd -t
        systemctl is-active ssh.service docker.service
        cd /workspace
        test -w .
        git --version
        docker compose version
        docker run --rm docker.io/library/alpine:3.22 echo "Inner Docker OK"
        podman run --rm -v "$PWD:$PWD" -w "$PWD" docker.io/library/alpine:3.22 \
            sh -ec "grep -q \" /workspace \" /proc/self/mountinfo && test -w . && echo \"Podman workspace OK\""
        echo "Verify this SSH host fingerprint on first login:"
        ssh-keygen -lf /var/lib/agent-ssh/ssh_host_ed25519_key
    '
    if [[ $overlay == compose.override.yaml ]]; then
        printf 'SSH on this host: ssh -p %s root@127.0.0.1\n' "${SSH_PORT:-2222}"
    else
        echo 'Worker ready. Test your custom connection from the client.'
    fi
}
case "$action" in
    doctor) doctor; exit ;;
    configure) configure; exit ;;
    status) compose ps --all; exit ;;
    stop) compose stop; exit ;;
    down) compose down; exit ;;
    check) check; exit ;;
esac
doctor
configure
compose config --quiet
if [[ -f Dockerfile ]]; then
    compose build agent-sandbox
else
    compose pull agent-sandbox
fi
# Pick up keys replaced since the last start. The named volumes survive recreation.
if ! compose up -d --force-recreate --no-build --wait --wait-timeout 240; then
    compose ps -a >&2
    die 'Startup failed. Inspect the logs for the services in the selected Compose files.'
fi
check
