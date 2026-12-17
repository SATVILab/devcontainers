# R base images

Use `ghcr.io/satvilab/devcontainers-main:r-<R>` for plain Rocker R or
`r-<R>-bioc-<release>` for an [official Bioconductor image](https://bioconductor.org/help/docker/).
These general images start R without a project hook or institutional provider.
The optional `-satvi` suffix sets provider environment variables only.
It adds no packages or filesystem layers. Use the [r-packages configuration](profile.md)
for persistent workspace storage on compatible images. Check the [published catalogue](https://github.com/SATVILab/devcontainers/releases)
before referencing a tag. The following matrix describes the build inputs.

| Plain R | Official R | Bioconductor | Distribution | Official CPU |
| --- | --- | --- | --- | --- |
| 3.6.3 | 3.6.3 | 3.10 | Debian buster | amd64 |
| 4.0.5 | 4.0.3 | 3.12 | Ubuntu focal | amd64 |
| 4.1.3 | 4.1.3 | 3.14 | Ubuntu focal | amd64 |
| 4.2.3 | 4.2.3 | 3.16 | Ubuntu jammy | amd64 |
| 4.3.3 | 4.3.3 | 3.18 | Ubuntu jammy | amd64, arm64 |
| 4.4.3 | 4.4.2 | 3.20 | Ubuntu noble | amd64, arm64 |
| 4.5.3 | 4.5.2 | 3.22 | Ubuntu noble | amd64, arm64 |
| 4.6.2 | 4.6.2 | 3.24 | Ubuntu resolute | amd64, arm64 |

For older Rocker-based Bioconductor environments, including missing patch
levels or arm64 on 3.14 and 3.16, pin the original image as
`ghcr.io/satvilab/devcontainers-main@sha256:…` using the
[historical CSV](https://github.com/SATVILab/devcontainers/releases/download/r-catalogue-47066115559/r-images.csv).
This also avoids changes to mutable tags. Plain R supports arm64 from 4.1.3.
R 3.6 and 4.0 are historical options. Current projr requires R 4.1 or newer.

Bioconductor 3.10–3.14 lack the current image binary configuration.
Plan for source builds there and wherever the repository omits a release,
architecture or pinned version. In particular, having an arm64 image
does not establish arm64 binary availability. Keep the original image's
BiocManager repositories and avoid using a newer release's binaries.

## Catalogue checks

The **R base images** workflow checks exact versions, distribution,
architecture and offline startup in three workspace layouts. It compares
the general and SATVI layer IDs and runs a disposable flowCore install
on 3.18 and 3.24 amd64 after checking BiocManager repositories before and
after renv activation. The 3.24 check includes ggcyto and CytoML and
tries matching bioc-release R-universe builds where the image repository
lacks coverage. No cytometry cache is baked in.

The [initial 3.24 amd64 run](https://github.com/SATVILab/devcontainers/actions/runs/48960804726/job/150589364100)
on 12 December 2026 found no live BiocManager container index before or
after activation. It installed flowCore 2.26.0 from bioc-release and its
14 dependencies as binaries, then constructed and read a flowFrame.
The separate renv 1.3.1 bootstrap compiled from source. All 26 tested
image and architecture pairs shared identical general and SATVI filesystem
layers (zero additional layer bytes). The upstream compressed amd64
layers totalled 1,435,739,589 bytes on 3.18 and 1,747,556,448 on 3.24.
These totals exclude manifests and do not account for shared local layers.

To repeat the current amd64 test from the repository root, run

```bash
ENTRY=$(jq -c '.[] | select(.bioc == "3.24") | .platform = "linux/amd64"' images/r-versions.json) bash images/build-r.sh
```

Inspect `images/out/` or the CI artifacts. Manual publication on main
attaches `r-images.csv` (base digests, architecture, profile and added
layer bytes) and `r-tests.csv` (general image size and cytometry result)
to a GitHub release. An untested row makes no package coverage claim.
