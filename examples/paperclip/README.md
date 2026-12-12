# Connect Paperclip

Use **root** with the corresponding private SSH key. Set the remote directory to the assigned project worktree, for example **/workspace/repos/project-xy**. Each agent manages its Podman tools in its own folder in the company repository. See the [project structure](../../README.md#project-structure) for checkout paths and the commit workflow. Install the runtime and agent CLI required by your chosen adapter. For Codex CLI, enable both the Node.js and Codex instructions in the [Dockerfile](../../Dockerfile), rebuild and choose the matching account in Paperclip. Test the environment, then test the agent. The default worker includes no agent CLI or provider credentials.

For local mode, a Paperclip process on the Docker host can reach **127.0.0.1:2222**. A Paperclip container has its own loopback interface. For a remote worker with a Cloudflare SSH hostname, use a client that supports Cloudflare's WebSocket transport.

## Optional bridge for a Paperclip container

The example [compose.client.yaml](compose.client.yaml) runs on the **Paperclip machine**. It assumes the existing Compose service is named **paperclip**. Keep the existing project name and any other Compose files. Copy the file alongside the Paperclip Compose file and add **SANDBOX_HOST=ssh-agent.example.com** to that project's .env, with your real hostname. Start the bridge after Paperclip is running.

~~~bash
docker compose -f compose.yaml -f compose.client.yaml up -d --no-deps ssh-bridge
~~~

The bridge shares the Paperclip service's network namespace. Set the SSH environment to **127.0.0.1**, port **2222**, if your Paperclip installation permits loopback SSH targets. Recreate the bridge whenever you recreate Paperclip. A policy requiring interactive authentication needs separate machine authentication for unattended use. This example does not provision Access credentials.

The bridge carries the SSH connection to the worker. A native Paperclip runner may initiate a separate WSS callback. Configure a reachable authenticated endpoint for that connection if required. The installer does not change the Paperclip server settings, firewall or Access rules.

[Paperclip SSH environments](https://github.com/paperclipai/paperclip-docs/blob/main/docs/experimental/environments.md) · [Cloudflare protocols](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/routing-to-tunnel/protocols/)
