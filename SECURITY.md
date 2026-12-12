# Security

Report suspected vulnerabilities privately through the repository's security reporting channel. Do not include private keys or provider credentials. Maintainers should enable private vulnerability reporting before launch.

Treat a root SSH session and the worker's Docker daemon as a single trust domain. Run different tenants in different workers, with separate keys, volumes, credentials and network policies. A container shares its host kernel. Use dedicated VMs for stronger isolation. The default deployment does not filter outgoing network access. Apply egress policy outside the worker.

If a token is exposed, revoke it with the provider and redeploy with replacement credentials. If a worker is compromised, rebuild on trusted infrastructure and validate any restored files and keys before reuse. Keep the outer Docker API and Proxmox management interface inaccessible to the agent.
