FROM ubuntu:24.04

ENV container=docker

RUN set -eux; \
    export DEBIAN_FRONTEND=noninteractive; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        systemd systemd-sysv openssh-server ca-certificates curl git \
        procps iproute2 iptables \
        libstdc++6 dbus passwd; \
    install -d -m 0755 /etc/apt/keyrings; \
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc; \
    chmod 0644 /etc/apt/keyrings/docker.asc; \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" > /etc/apt/sources.list.d/docker.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin \
        podman crun netavark aardvark-dns; \
    # VFS works on the worker's writable layer without a nested overlay mount.
    install -d /etc/containers; \
    printf '%s\n' '[storage]' 'driver = "vfs"' 'runroot = "/run/containers/storage"' \
        'graphroot = "/var/lib/containers/storage"' > /etc/containers/storage.conf; \
    usermod --password '*' root; \
    install -d -m 0750 /workspace; \
    install -d -m 0755 /etc/agent-access; \
    install -d -m 0700 /var/lib/agent-ssh; \
    rm -f /etc/ssh/ssh_host_*; \
    systemctl disable ssh.socket; \
    systemctl enable ssh.service docker.service containerd.service; \
    rm -rf /var/lib/apt/lists/*; \
    rm -f /var/lib/dbus/machine-id; \
    : > /etc/machine-id

# Optional SSH agent entry point. Project tools run in Podman containers.
# For Codex CLI, enable both instructions below.
# COPY --from=node:24-bookworm-slim /usr/local/ /usr/local/
# RUN npm install -g @openai/codex && npm cache clean --force

COPY --chmod=644 AGENTS.md /etc/agent-ssh-devbox/AGENTS.md
RUN install -d -m 0700 /root/.codex && install -d -m 0755 /etc/claude-code && \
    ln -s /etc/agent-ssh-devbox/AGENTS.md /root/.codex/AGENTS.md && \
    ln -s /etc/agent-ssh-devbox/AGENTS.md /etc/claude-code/CLAUDE.md
COPY image/sshd_config /etc/ssh/sshd_config
COPY --chmod=755 image/prepare-ssh.sh /usr/local/sbin/prepare-agent-ssh
COPY image/ssh-prepare.conf /etc/systemd/system/ssh.service.d/10-agent.conf

EXPOSE 22
STOPSIGNAL SIGRTMIN+3
ENTRYPOINT ["/sbin/init"]
