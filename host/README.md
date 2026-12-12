# Prepare the Docker host

Use a dedicated Linux worker. Sysbox is an OCI runtime invoked by the outer Docker daemon before the worker process starts. Running its installer inside the worker image cannot register it on that host.

## Fresh Ubuntu 24.04 worker

If the host is already configured, skip installation and run **./deploy.sh doctor** from the project root. For a fresh, dedicated Ubuntu 24.04 machine with systemd and kernel 6.8 or newer, review the scripts in this directory and run the following from the source checkout.

~~~bash
sudo bash host/prepare-ubuntu.sh
sudo bash deploy.sh doctor
~~~

The helper installs Docker Engine, the Compose plugin and Sysbox CE 0.7.2. It downloads the package matching amd64 or arm64 and checks its SHA-256 value against the [Sysbox release](https://github.com/nestybox/sysbox/releases/tag/v0.7.2). The Sysbox installer registers the runtime and may restart Docker. The helper declines to modify a Docker host that already has containers. On an existing server use the [vendor's installation guide](https://github.com/nestybox/sysbox/blob/master/docs/user-guide/install-package.md). Docker administrator permissions are powerful. Restrict them to trusted operators.

## Proxmox LXC

Run the host steps **inside the isolated worker LXC**. Keep the Proxmox node outside the installation. Nested runtimes depend on the actual kernel and security policy. A stock unprivileged LXC with only the default 65,536 mapped IDs is unlikely to have the additional IDs Sysbox needs. Check the effective UID and GID maps, nesting, keyctl, FUSE, cgroups and storage-driver support. The helper does not allocate subordinate IDs, edit the hypervisor or disable AppArmor.

~~~bash
cat /proc/self/uid_map /proc/self/gid_map
ls -l /dev/fuse
docker info --format '{{json .Runtimes}}'
journalctl -u sysbox-mgr -u sysbox-fs -u docker --no-pager -n 50
~~~

Proxmox documents freezing issues with FUSE mounts. Plan a stopped backup for that case. If the nested runtime fails the probe, use a dedicated Linux VM or resolve the host configuration first. Do not mount the outer Docker socket into an untrusted worker.

[Proxmox container features](https://github.com/proxmox/pve-docs/blob/master/generated/pct.conf.5-opts.adoc) · [Sysbox security](https://github.com/nestybox/sysbox/blob/master/docs/user-guide/security.md) · [Docker installation](https://docs.docker.com/engine/install/ubuntu/)
