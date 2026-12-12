# Optional SSH tunnel

This example adds a separate cloudflared service to the worker. Only that service receives the tunnel token. It shares a Compose network with the SSH service and publishes no host ports.

## Enable

Use the repository source tree. Run the following from the project root. If another custom overlay is active, take it down and back up **config/compose.yaml** before switching.

~~~bash
bash examples/cloudflared/enable.sh
~~~

Provide your public SSH key on first use and the token for a dedicated remotely managed tunnel. The script installs a copy of [the override](compose.yaml) as **config/compose.yaml** and invokes the standard installer. It stores the token under **config/tunnel-token**. Only the owner should be able to traverse **config/**. The token file itself must be readable by the non-root connector through the read-only secret mount. Use **bash examples/cloudflared/enable.sh --rotate** to supply a replacement token. Revoke compromised credentials at the provider.

Set your tunnel's published SSH origin to **ssh://agent-sandbox:22**. For interactive SSH, install cloudflared on your client and adapt this SSH config.

~~~sshconfig
Host my-devbox
    HostName ssh-agent.example.com
    User root
    IdentityFile ~/.ssh/devbox
    ProxyCommand cloudflared access ssh --hostname %h
~~~

Connect with **ssh my-devbox** and verify the fingerprint. Choose an appropriate access policy. Without a front-end access policy the public hostname allows anyone with a compatible client to attempt SSH authentication. The connector health check verifies the tunnel's local readiness. Test the actual route from your client.

## Return to loopback SSH

From the project root, run **bash deploy.sh down** while the tunnel overlay is active. Move **config/compose.yaml** out of the way, then run **bash deploy.sh**. Remove the saved token if it is no longer needed. Revoke the tunnel or remove its route separately.

[Cloudflare SSH protocols](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/routing-to-tunnel/protocols/) · [Connector parameters](https://developers.cloudflare.com/tunnel/reference/run-parameters/)
