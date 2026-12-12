# SATVILab dev containers

**For most R and Bioconductor projects, use `ghcr.io/satvilab/devcontainers-main:v0.5.0`.**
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
  "image": "ghcr.io/satvilab/devcontainers-main:v0.5.0"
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
| Everyday development | `v0.5.0` | Official Bioconductor 3.24 with SATVILab development tools |
| A specific R and Bioconductor release | `r-4.6.2-bioc-3.24` and similar tags | Official Bioconductor in the new catalogue, Rocker in the historical catalogue |
| A specific R version alone | `r-4.6.2` and similar tags | Rocker |

## Development tools

The development image includes arf 0.7.2, setupmjr 0.15.0 and repos 2.10.0.
When the container is created, `setupmjr r` configures arf and writes
`~/.lintr` for `rstudio`. It preserves existing files. The default lint
rules relax object naming and name length checks. Install the lintr
package in your project to run linting.

The image includes [renv-cache 1.18.1](https://miguelrodo.github.io/DevContainerFeatures/features/renv-cache.html).
The built-in cache contains a small test fixture. For offline work, prewarm
your project's dependencies and keep `/renv/runtime` writable.

## R base images

The [catalogue workflow](.github/workflows/r-images.yml) builds general
Rocker and official Bioconductor images without project startup hooks.
See the [image matrix and test results](images/README.md) for supported
R patches, architectures, optional `-satvi` variants and historical digests.
Check the [published catalogue](https://github.com/SATVILab/devcontainers/releases)
before selecting a tag. The previous catalogue used Rocker for both variants.

## Adding or updating a container

A pull request changing the default development image builds a local candidate.
It checks the console configuration and restores a locked package as
`rstudio` with networking disabled. The default image can be released from
**Pre-build Dev Container** on `main` with an exact version or a version bump.

Images are built and stored in this repository's GitHub Container Registry using the [`MiguelRodo/actions/prebuild-devcontainer`](https://github.com/MiguelRodo/actions) GitHub Action. A new image is built and published whenever a tag is pushed.

- **Default (`main`) container:** push a tag matching `v*` (e.g. `v1.0.1`). Always increment the version.
- **New container:** create a branch whose name reflects the container's purpose (e.g. `python`), then push a tag matching `<branch>-v*` (e.g. `python-v1.0.0`).

## License

[MIT](LICENSE) © Miguel Julio Rodo
