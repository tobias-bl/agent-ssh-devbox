#!/usr/bin/env bash
set -euo pipefail
docker run --rm --network none --entrypoint /bin/sh "${1:?image required}" -ec '
    test ! -e /etc/ssh/agent_authorized_keys
    test ! -e /etc/agent-access/authorized_keys
    test ! -e /var/lib/agent-ssh/ssh_host_ed25519_key
    test -z "$(find /etc/ssh -name "ssh_host_*_key" -print -quit)"
    if /usr/local/sbin/prepare-agent-ssh 2>/dev/null; then exit 1; fi
    mkdir -p /etc/agent-access
    ssh-keygen -q -t ed25519 -N "" -f /tmp/test
    cp /tmp/test.pub /etc/agent-access/authorized_keys
    /usr/local/sbin/prepare-agent-ssh
    cmp /tmp/test.pub /etc/ssh/agent_authorized_keys
    /usr/sbin/sshd -t
    /usr/sbin/sshd -T | grep -Fx "authenticationmethods publickey"
    test -x /sbin/init
    docker --version
    dockerd --version
    docker compose version
    podman --version
    rules=/etc/agent-ssh-devbox/AGENTS.md
    test -s "$rules"
    test /root/.codex/AGENTS.md -ef "$rules"
    test /etc/claude-code/CLAUDE.md -ef "$rules"
    git --version
'
