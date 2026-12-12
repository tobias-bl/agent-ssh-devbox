# agent-ssh-devbox operator guide

Run on a Linux Docker Engine with Compose v2, Bash, OpenSSH client tools and Sysbox registered as **sysbox-runc**. The host needs network access to the registries to pull images and run the Alpine smoke test.

## Start

For a published release, download **agent-ssh-devbox.tar.gz** and **SHA256SUMS** from the same release. Verify and extract them on the Docker host.

~~~bash
sha256sum -c SHA256SUMS
tar -xzf agent-ssh-devbox.tar.gz
cd agent-ssh-devbox
bash deploy.sh
~~~

A release pulls the image by digest. Keep the company checkout at **/workspace/repos/company** and project checkouts alongside it. Each agent creates `workspace/<agent-id>/` inside its company checkout and commits its Podman tool definitions there. Set the remote working directory to the assigned project worktree. Project changes are committed on that project's branch.

Provide an SSH public key when prompted. If you need a new key, generate it on your client with **ssh-keygen -t ed25519 -f ~/.ssh/devbox**. Paste only the contents of the .pub file. The default SSH endpoint is local to the Docker host. Compare its fingerprint with the one printed by the installer.

~~~bash
ssh -i ~/.ssh/devbox -p 2222 root@127.0.0.1
~~~

For an unattended install, first create a private **config/** directory with mode 0700. Put the public key in **config/authorized_keys** and run **bash deploy.sh**. No other input is required.

The worker provides default agent instructions at `/etc/agent-ssh-devbox/AGENTS.md`. Codex CLI and Claude Code use their standard instruction paths. For other agents, have the launcher load the file into the session instructions.

## Commands

| Command | Effect |
| --- | --- |
| **bash deploy.sh doctor** | Checks the host runtime with a temporary mapped container. |
| **bash deploy.sh configure** | Validates and prepares the public key without starting Docker. |
| **bash deploy.sh** | Builds or pulls the image and recreates the selected services. Finish active work first. |
| **bash deploy.sh check** | Checks SSH configuration, verifies distinct Docker daemon IDs and runs Alpine with both Docker and Podman. |
| **bash deploy.sh status** | Shows the configured services. |
| **bash deploy.sh rotate** | Replaces the public key and redeploys. The old login key is removed. |
| **bash deploy.sh stop** | Stops the project. |
| **bash deploy.sh down** | Removes the project containers and network while keeping named volumes. |

## Other connection methods

To replace the local SSH port with a different connection, run **bash deploy.sh down** before changing the configuration. Put your Compose overlay in **config/compose.yaml** and run **bash deploy.sh**. The installer uses **compose.yaml** plus exactly one overlay. Service paths are relative to the project root. This example joins the worker to an existing private Docker network.

~~~yaml
services:
  agent-sandbox:
    networks: [default, private]
networks:
  private:
    external: true
    name: my-private-network
~~~

A client on that network can use **agent-sandbox:22**. Replace the network name with your own. Only attach networks whose members should reach SSH. See the **examples/** directory in the source checkout for optional integrations. When using a custom overlay, use the installer or explicitly pass **-f compose.yaml -f config/compose.yaml** to Compose. Plain **docker compose up** auto-loads the local override.

## Upgrade and recover

Keep **config/** private and back it up separately. The **workspace** and **ssh-host-keys** named volumes persist during recreation. Back them up before replacing the host. A fresh worker without these volumes has an empty workspace and a new SSH host key. The inner Docker cache and credentials outside the workspace are disposable.

The Compose project name defaults to **agent-ssh-devbox**. Use **COMPOSE_PROJECT_NAME** to run separate instances and choose a different **SSH_PORT** for each local instance. Keep the same project name, host and volume backups when upgrading. To migrate an older **agent-sandbox** deployment, stop its services using the previous version and set **COMPOSE_PROJECT_NAME=agent-sandbox** in your shell before starting the new version. Copy the authorized keys and deliberately select the connection method. A previous mode file has no effect here.

For a new release, extract into a private directory, transfer the configuration and run the installer. Roll back using the older verified bundle and the same project name. If the check fails, inspect the service logs and the Sysbox service on the Docker host.
