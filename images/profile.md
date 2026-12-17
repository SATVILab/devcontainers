# Optional SATVI profile

For a plain catalogue image or compatible third-party R base, add
[r-packages](https://github.com/MiguelRodo/DevContainerFeatures/blob/main/src/r-packages/NOTES.md)
once in the project configuration. Skip this step on development images
that already manage storage. On Linux amd64 the Feature supplies the
`renv3` CLI and matching R package. Run `renv3 doctor` after creation.

```json
{
  "image": "bioconductor/bioconductor_docker:RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363",
  "remoteUser": "rstudio",
  "features": {
    "ghcr.io/miguelrodo/devcontainerfeatures/r-packages:1.1.0": { "renvvvVersion": "0.16.0" }
  },
  "containerEnv": {
    "RENVVV_PROVIDER_PROFILE": "${localEnv:RENVVV_PROVIDER_PROFILE:satvi}",
    "RENVVV_PROVIDER_SATVI_URLS": "https://satvilab.r-universe.dev",
    "RENVVV_PROVIDER_URLS": "${localEnv:RENVVV_PROVIDER_URLS:}"
  }
}
```

- Docker, WSL and Codespaces connect `.r-packages` in the workspace to
  `/r-packages` at creation. Keep the checkout for reuse across rebuilds.
  Leave the baked `/renv/cache` visible. Restore explicitly in the
  project with `renv3 restore --exact` to use the selected provider. Check
  `renv::status()`. The storage Feature does not activate projects.
- General images omit institutional settings. The `-satvi` catalogue
  variants already supply the SATVI profile. On those images the
  `containerEnv` block is optional. To opt out, set
  `RENVVV_PROVIDER_PROFILE=none` before creating the container. To
  change institutions, set it to `custom` and set `RENVVV_PROVIDER_URLS`
  to comma-separated compatible repository URLs. Recreate the container
  after changing settings. A profile does not replace pinned Git sources
  or change repository origins recorded in a lockfile.
- For CytoML releases requiring ggcyto, include **both** packages in
  the project's reviewed dependencies. If ggcyto is missing, install
  with `renv::install("bioc::ggcyto")` for the matching Bioconductor
  release and review any snapshot separately. Verify both namespaces
  with `library(ggcyto); library(CytoML)` before running the analysis.

See the [cross-platform restore example](https://github.com/SATVILab/devcontainers/blob/main/benchmark/README.md)
and [SATVI binary catalogue](https://github.com/SATVILab/r-binaries)
for coverage and missing package requests.

The layer-free base-image variants carry provider settings only. To build
a project cache from a reviewed GitHub Release catalogue, use the
[main image prewarm recipe](../approved-binaries/README.md). It keeps
the optional catalogue separate from repository URLs and leaves the
general images independent of SATVI.
