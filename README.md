# SATVILab dev containers

**For most R and Bioconductor projects, use `ghcr.io/satvilab/devcontainers-main:v0.5.0`.**
SATVILab builds this [dev container](https://containers.dev/) on the
[official Bioconductor 3.24 image](.devcontainer/Dockerfile) with R 4.6.2.
It adds Quarto with TinyTeX, the arf R console, a shared renv package cache
and tools for setting up projects and cloning repositories.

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

## Which image should I use?

All tags below belong to `ghcr.io/satvilab/devcontainers-main`. For transcriptomics,
replace `*` with the run ID and attempt from the published tag.

| Use case | Tag | Base |
| --- | --- | --- |
| Everyday development | `v0.5.0` | Official Bioconductor 3.24 with SATVILab development tools |
| [Transcriptomics comparisons](transcriptomics/README.md) on Linux x86-64 with Docker or Apptainer | `transcriptomics-current-*` or `transcriptomics-historical-*` | Official Bioconductor 3.24 or 3.18 with analysis packages |
| A specific R version with minimal Bioconductor setup | `r-4.6.2-bioc-3.24` and similar tags | Rocker with BiocManager and BiocVersion |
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

## Rocker images for specific R versions

The [R base image workflow](.github/workflows/r-images.yml) builds the latest
patch of each R series from 3.6 through 4.6. Both `r-<r-version>` and
`r-<r-version>-bioc-<bioconductor-version>` start from `rocker/r-ver` and
have no project installation hooks. The [`-bioc-` variant](images/Dockerfile)
installs BiocManager and BiocVersion to select the matching release.
For the official Bioconductor environment with SATVILab tools, use the
[development image](#start-a-project).

A publish run smoke-tests the images and attaches `r-images.csv` to its
[GitHub release](https://github.com/SATVILab/devcontainers/releases).
The catalogue records exact versions, image digests and the architectures that
passed the startup tests. R 3.6 and 4.0 are for historical projects. Current
projr needs R 4.1 or newer.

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
