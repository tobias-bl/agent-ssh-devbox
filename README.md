# agent-ssh-devbox

A self-hosted SSH workspace with its own Docker daemon. Bring your own agent, development tools and connection method.

The default deployment starts one Ubuntu 24.04 container with systemd, OpenSSH, Git, Podman, Docker Engine, Compose and Buildx. SSH listens on the Docker host's loopback interface at port 2222. The worker starts with no agent CLI, provider credentials or tunnel. Your files live in the **/workspace** volume.

## Architecture

```mermaid
flowchart TD
    G[GitHub Repository] --> A[GitHub Actions]
    A --> R[GitHub Container Registry]
    R -->|docker pull| D

    subgraph H["User's Linux Host"]
        D[Docker Engine]
        D --> C["cloudflared (optional)"]
        D -->|Sysbox| S

        subgraph S[Agent Sandbox]
            SSH[SSH Server]
            AI["Coding agent CLI (optional)"]
            P[Podman] --> T[Project tool containers]
            DD[Docker Daemon]
        end
    end
```

## Start from source

Use a dedicated Linux Docker host with Compose v2, Bash, OpenSSH client tools and the **sysbox-runc** runtime. See [host preparation](host/README.md) for a fresh Ubuntu machine or Proxmox LXC.

~~~bash
bash deploy.sh
ssh -p 2222 root@127.0.0.1
~~~

On the first run, paste your public SSH key and verify the host fingerprint printed by the installer. To use a nondefault identity, add **-i /path/to/private-key** on your client. The private key stays on your client. To choose another loopback port, export **SSH_PORT** before starting.

The source checkout builds locally. A published [deployment bundle](docs/QUICKSTART.md) pulls the prebuilt image by digest. Both use the same startup command.

## Project structure

Keep the company repository and project repositories side by side on the persistent workspace volume.

```text
/workspace/
└── repos/
    ├── company/
    │   └── workspace/
    │       ├── agent-alpha/
    │       │   └── Containerfile
    │       └── agent-beta/
    │           └── Containerfile
    ├── project-xy/
    └── project-z/
```

Each agent creates and maintains its own `workspace/<agent-id>/` directory in the company repository. It keeps its Podman Containerfile, tool scripts and related lockfiles there so it can reuse the same tools across projects. At task completion, it commits workspace changes to the company repository and project code to the corresponding project repository. Give concurrent writers separate Git worktrees and branches for each repository they edit.

## Agent tools

For example, `agent-alpha` can put the following in `company/workspace/agent-alpha/Containerfile` to run pytest against `project-xy`.

~~~dockerfile
FROM docker.io/library/python:3.13-slim
RUN pip install --no-cache-dir pytest==8.4.2
~~~

After SSH login, build the image from the agent's tool directory and run it with the project as its working directory. Use the assigned checkout paths when working in separate Git worktrees.

~~~bash
tools_dir=/workspace/repos/company/workspace/agent-alpha
project_dir=/workspace/repos/project-xy
tool_image=$(podman build -q "$tools_dir") &&
  podman run --rm -v "$project_dir:/project" -w /project "$tool_image" python -m pytest
~~~

## Default agent instructions

The worker installs the repository's [AGENTS.md](AGENTS.md) at `/etc/agent-ssh-devbox/AGENTS.md`. Codex CLI and Claude Code have links to this file at their default instruction paths. For another SSH agent, configure its launcher to read the file on the worker and include its contents in the agent's instructions at the start of every session. Pass the agent ID, project worktree and branch with the task.

Install the CLI required by your runner. For example, to enable Codex CLI over SSH, uncomment the Node.js and Codex instructions in the [worker Dockerfile](Dockerfile) and rebuild with **bash deploy.sh**.

## Choose a connection

The base [compose.yaml](compose.yaml) publishes no ports. The [default override](compose.override.yaml) adds loopback SSH. The installer uses **config/compose.yaml** instead when present. This lets you plug in a proxy, VPN, shared Docker network or other connection without modifying the worker image.

- [Optional Cloudflare Tunnel](examples/cloudflared/README.md) runs a separate connector and publishes no host port.
- [Optional Paperclip integration](examples/paperclip/README.md) documents the SSH environment and client bridge.
- [Deployment and recovery](docs/QUICKSTART.md) explains custom overlays and persistent data.
- [Publishing a release](docs/RELEASING.md) explains the GitHub workflow and registry settings.

## Isolation

The SSH user is root inside the worker. Treat one devbox as one trust boundary. The outer Docker socket stays outside the worker. Sysbox still shares the host kernel. Use separate VMs where stronger isolation is needed and control network egress outside the worker. Read [SECURITY.md](SECURITY.md) before granting access to untrusted code.
