# devcontainers

Semantically versioned, pre-built [dev containers](https://containers.dev/) intended to be used as the base for other project devcontainers.

## Available containers

| Branch | Description | Image |
|--------|-------------|-------|
| `main` | R 4.6.2, Bioconductor 3.24, Quarto, Python, arf and renv-cache | `ghcr.io/satvilab/devcontainers-main:<tag>` |
| `<name>` | Branch name describes the container (e.g. `python`) | `ghcr.io/satvilab/devcontainers-<name>:<tag>` |

## How to use

Add a `.devcontainer/devcontainer.json` to your project referencing the desired image. For example:

```json
{
  "image": "ghcr.io/satvilab/devcontainers-main:v0.5.0",
  "customizations": {
    "vscode": {
      "extensions": [
        "quarto.quarto",
        "mathematic.vscode-pdf"
      ]
    }
  }
}
```

This works with both VS Code and [Positron](https://github.com/posit-dev/positron).

The development image includes arf 0.7.2, setupmjr 0.15.0 and repos 2.10.0.
When the container is created, `setupmjr r` configures arf and writes
`~/.lintr` for `rstudio`. It preserves existing files. The default lint
rules relax object naming and name length checks. Install the lintr
package in your project to run linting. Run `arf` to start R.

The image includes [renv-cache 1.18.1](https://miguelrodo.github.io/DevContainerFeatures/features/renv-cache.html).
The built-in cache contains a small test fixture. For offline work, prewarm
your project's dependencies and keep `/renv/runtime` writable. To restore
a project manually, run `renv-cache-restore --restore` in its root.

## R base images

The R base image workflow builds the latest patch of each R series from 3.6
through 4.6. The plain images use Rocker and have no project installation
hooks. The Bioconductor images add the matching Bioconductor release. The
plain tags are `r-<r-version>` and the Bioconductor tags are
`r-<r-version>-bioc-<bioconductor-version>`, both in
`ghcr.io/satvilab/devcontainers-main`.

A publish run smoke-tests the images and attaches `r-images.csv` to its
[GitHub release](https://github.com/SATVILab/devcontainers/releases).
The catalogue records exact versions, image digests and the architectures that
passed the startup tests. R 3.6 and 4.0 are for historical projects. Current
projr needs R 4.1 or newer.

## Transcriptomics

[Two Bioconductor environments](transcriptomics/README.md) support historical and current R package comparisons on Linux x86-64, including Apptainer on a cluster.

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
