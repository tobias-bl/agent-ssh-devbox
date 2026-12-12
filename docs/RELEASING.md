# Publish the first release

1. Choose a license and add a LICENSE file before inviting reuse. This starter makes no license choice for you. Review redistribution terms for included software.
2. Upload the contents of the source directory to your GitHub repository, including **.github/workflows/release.yml**, **.dockerignore** and **.gitignore**. Preserve executable bits. Keep local credentials out of Git.
3. Enable Actions, allow GitHub Packages publishing and protect release tags. The two native builds use GitHub-hosted Ubuntu 24.04 x64 and ARM64 runners. A public repo with both runner types is the intended target.
4. Push **main**. Check the CI results. On a dedicated, compatible Docker host, run **bash deploy.sh**, verify the displayed fingerprint and sign in over SSH. Test any optional integrations you plan to use separately. GitHub CI checks the installer, image build, key handling and tools. These checks do not exercise nested Docker under Sysbox.
5. For the first version, push a new stable semantic tag from the reviewed commit.

~~~bash
git tag -a v0.1.0 -m "First release"
git push origin v0.1.0
~~~

The workflow uses the built-in GitHub token. The tag jobs push platform images, assemble a multi-platform manifest at **ghcr.io/owner/repository:v0.1.0** and attach **agent-ssh-devbox.tar.gz** and **SHA256SUMS** to the GitHub release. The image name is computed from the actual lowercase owner and repository. No personal registry credentials are stored in the repository.

6. After the first push, inspect the GHCR package. If you intend to distribute publicly, make the **package** public in its settings. GitHub documents this visibility change as irreversible. Verify anonymous pulls from a clean Docker configuration before announcing the release. GitHub's automatic source archives are separate from the prebuilt deployment download.

A release archive contains only two Compose files, the installer and the operator guide. The worker image is referenced by immutable SHA-256 digest. Optional examples stay in the source tree. Source builds can resolve newer Ubuntu packages and base image tags. The smoke-test Alpine image is pulled separately. Keep the referenced package versions available for rollback. Publish a new version instead of moving a published tag.

[GitHub Container Registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry) · [Package visibility](https://docs.github.com/en/packages/learn-github-packages/configuring-a-packages-access-control-and-visibility)
