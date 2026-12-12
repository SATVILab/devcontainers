# Optional SATVI profile

A dedicated SATVI Feature would configure the same provider variables
and require a separate release. Use the existing
[renv-cache Feature](https://github.com/MiguelRodo/DevContainerFeatures/blob/main/src/renv-cache/NOTES.md#development-startup)
for restoration and set the profile in one project file. This also works
on a compatible third-party R image. The example targets renv-cache
1.19.1 with [provider discovery](https://github.com/MiguelRodo/renvvv/issues/91)
and [binary policy](https://github.com/MiguelRodo/renvvv/issues/92) support
in renvvv. Check those releases first. With 1.18.1, omit `partitionRuntime`
and use `--restore` for exact restoration.

```json
{
  "image": "bioconductor/bioconductor_docker:RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363",
  "remoteUser": "rstudio",
  "features": {
    "ghcr.io/miguelrodo/devcontainerfeatures/renv-cache:1.19.1": {
      "partitionRuntime": true
    }
  },
  "mounts": ["source=renv-runtime,target=/renv/runtime,type=volume"],
  "containerEnv": {
    "RENVVV_PROVIDER_PROFILE": "${localEnv:RENVVV_PROVIDER_PROFILE:satvi}",
    "RENVVV_PROVIDER_SATVI_URLS": "https://satvilab.r-universe.dev",
    "RENVVV_PROVIDER_URLS": "${localEnv:RENVVV_PROVIDER_URLS:}"
  },
  "remoteEnv": {
    "RENV_CACHE_RUNTIME": "${localEnv:RENV_CACHE_RUNTIME:/workspaces/.renv-runtime}"
  },
  "postCreateCommand": ["renv-cache-restore", "--development"]
}
```

- On Docker or WSL, run `export RENV_CACHE_RUNTIME=/renv/runtime` in
  the shell launching the editor. The named volume survives rebuilds on
  that host. Codespaces uses `/workspaces/.renv-runtime` outside the
  checkout until the codespace is deleted. Keep `/renv/cache` visible.
- General images omit institutional settings. The `-satvi` catalogue
  variants already supply the SATVI profile. On those images the
  `containerEnv` block is optional. To opt out, set
  `RENVVV_PROVIDER_PROFILE=none` before creating the container. To
  change institutions, set it to `custom` and set `RENVVV_PROVIDER_URLS`
  to comma-separated compatible repository URLs. Recreate the container
  after changing settings. A profile does not replace pinned Git sources
  or change repository origins recorded in a lockfile.
- Development startup requests `exact_or_newer`. For reproducibility
  set `RENVVV_BINARY_POLICY` to `exact` in `containerEnv` or run
  `renv-cache-restore --restore` in a clean project library. Check
  failures and version deviations before analysis. CI defaults to exact.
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
