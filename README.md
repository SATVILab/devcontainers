# SATVILab dev containers

**For most R and Bioconductor projects, use `ghcr.io/satvilab/devcontainers-main:v0.6.0`.**
SATVILab builds this [dev container](https://containers.dev/) on the
[official Bioconductor 3.24 image](.devcontainer/Dockerfile) with R 4.6.2.
It adds Quarto with TinyTeX, the arf R console, a shared renv package cache
and tools for setting up projects and cloning repositories.

[Configure optional release binaries and verify an offline image build](approved-binaries/README.md).

## Start a project

Save this as `.devcontainer/devcontainer.json` in your project and reopen
the project in a container using VS Code or [Positron](https://github.com/posit-dev/positron).

```json
{
  "image": "ghcr.io/satvilab/devcontainers-main:v0.6.0"
}
```

Run `arf` in the container terminal to start R. To restore packages from
your project's `renv.lock`, run `renv-cache-restore --restore` in the
project root.

For Quarto and PDF previews in VS Code, you can also add the
`quarto.quarto` and `mathematic.vscode-pdf` extensions under
`customizations.vscode.extensions` in the same file.

For a portable setup on another compatible image, see the
[optional SATVI profile](images/profile.md). It uses one project
configuration for the SATVI, general and custom provider settings.

## Which image should I use?

All tags below belong to `ghcr.io/satvilab/devcontainers-main`.

| Use case | Tag | Base |
| --- | --- | --- |
| Everyday development | `v0.6.0` | Official Bioconductor 3.24 with SATVILab development tools |
| A specific R and Bioconductor release | `r-4.6.2-bioc-3.24` and similar tags | Official Bioconductor in the new catalogue, Rocker in the historical catalogue |
| A specific R version alone | `r-4.6.2` and similar tags | Rocker |

## Development tools

The development image includes arf 0.7.2, setupmjr 0.19.0 and repos 2.11.0.
When the container is created, `setupmjr r` configures arf and writes
`~/.lintr` for `rstudio`. It preserves existing files. The default lint
rules relax object naming and name length checks. Install the lintr
package in your project to run linting.

The pinned `v0.6.0` image includes [renv-cache 1.19.1](https://miguelrodo.github.io/DevContainerFeatures/features/renv-cache.html).
The built-in cache contains a small test fixture. For offline work, prewarm
your project's dependencies and keep `/renv/runtime` writable.

## R base images

The [catalogue workflow](.github/workflows/r-images.yml) builds general
Rocker and official Bioconductor images without project startup hooks.
See the [image matrix and test results](images/README.md) for supported
R patches, architectures, optional `-satvi` variants and historical digests.
Check the [published catalogue](https://github.com/SATVILab/devcontainers/releases)
before selecting a tag. The previous catalogue used Rocker for both variants.

## Building the current branch

The [development configuration](.devcontainer/devcontainer.json) uses
`ghcr.io/miguelrodo/devcontainerfeatures/r-packages:1.2.0` as its only R
storage Feature. Rebuild from source to use it. Published tags keep their
original storage layout. Avoid layering another storage Feature onto either image.

On Linux amd64 the Feature installs the `renv3` CLI and matching renvvv
0.17.0 R package. Run `renv3 doctor` to check them. The Feature prewarms
only exact versions for the pinned public smoke fixture. At creation the Feature connects private workspace storage in
`.r-packages` to `/r-packages`, leaving `/renv/cache` visible. Opening a
workspace leaves project dependencies unchanged. In an activated project
with a reviewed lock, run `Rscript -e 'renv::restore(prompt = FALSE)'` and
check `renv::status()`. Warm your project's own dependencies before going offline.

## Verify this image

Use `ghcr.io/satvilab/devcontainers-main@sha256:4f06bc9cb0350e4fe153412b68dc141b45fb69c8d2eb200a4022701772d5deea` to reproduce `v0.6.0` from the [published build](https://github.com/SATVILab/devcontainers/actions/runs/49088277643). Review the [startup checks](https://github.com/SATVILab/devcontainers/actions/runs/49088675406) before updating a project.

## Adding or updating a container

A pull request changing the default development image builds a local candidate.
It checks the console configuration and restores a locked package as
`rstudio` with networking disabled.

Use **Pre-build Dev Container** with the intended `target_branch` and either an exact new version or a bump. The workflow reads previous versions from GHCR. Manual and tag builds share one publication queue.

A tag such as `v1.2.3` targets `main`. The tag `python-v1.2.3` targets the `python` branch and publishes `devcontainers-python:v1.2.3`. The tagged commit must be on the target branch. Use this only on branches with the v4 workflow. Keep experiments on manual dispatch and preserve historical tags.

Only a full release can advance `latest` or a shorter version tag. For reproducibility record the exact image digest, rebuild with that digest and check startup. To roll back, restore the previous digest and rebuild using compatible runtime storage.

## License

[MIT](LICENSE) © Miguel Julio Rodo
