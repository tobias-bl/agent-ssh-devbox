#!/bin/sh
set -eu
umask 077
input=/etc/agent-access/authorized_keys
ssh-keygen -lf "$input" >/dev/null
install -o root -g root -m 0600 "$input" /etc/ssh/agent_authorized_keys
install -d -m 0755 /run/sshd
install -d -m 0700 /var/lib/agent-ssh
key=/var/lib/agent-ssh/ssh_host_ed25519_key
if [ ! -e "$key" ]; then
    ssh-keygen -q -t ed25519 -N '' -f "$key"
fi
ssh-keygen -lf "$key"
