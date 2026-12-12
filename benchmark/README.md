# Restore a cytometry project

Use the R patch and Bioconductor release recorded by the project. Check for
disagreement between the Bioconductor section and the BiocVersion package
before choosing an image. For example, the ACS report profile declares
3.15 but pins BiocVersion 3.16.0. Resolve that discrepancy with the analysis
owner before interpreting results.

Use [renvvv 0.10.2](https://github.com/MiguelRodo/renvvv/releases/tag/v0.10.2)
with renv 1.3.1 in the tooling library. The container example targets
[renv-cache 1.19.1](https://github.com/MiguelRodo/DevContainerFeatures/pull/354).
The released `ghcr.io/satvilab/devcontainers-main:v0.5.0` contains
renv-cache 1.18.1. Use `renv-cache-restore --restore` there. The
`--development` examples below require an image that supports this option.
Do not install a second storage Feature on top of an existing one.
The Feature can use its image tools for development when the project pins
an older renv. Ordinary project sessions still load that pin.

## One project, different hosts

Use the [single project configuration](../images/profile.md) on Docker, WSL
and Codespaces. The optional SATVI settings work on an official image as
well as on a derived one. See the [image matrix](../images/README.md) for
the patch version and architecture of each base.

| Environment | Getting started | What persists |
|---|---|---|
| Native R | Use the matching R and system libraries. Install the policy-capable renvvv and renv in a tooling library. Run the R example below from the project. | The user's renv cache survives removal of a project library. Keep separate cache roots for incompatible builds. |
| Docker | Export `RENV_CACHE_RUNTIME=/renv/runtime` before launching the editor. Reopen in the container. | A named volume on that Docker host survives rebuilds until removed. |
| WSL | Use the same export and project file from a Linux shell with Docker integration enabled. | The volume belongs to the selected Docker engine. Use Linux packages. |
| Codespaces | Leave the runtime override unset to use `/workspaces/.renv-runtime` outside the checkout. | Rebuilding the same codespace preserves workspace storage. A new codespace needs a new cache. |
| Apptainer | Use the [launcher](https://github.com/MiguelRodo/apptainermjr#use-a-private-renv-runtime) with private, persistent scratch storage. | Keep the scratch path and a compatible SIF available. Scratch may be purged by the cluster. |

For development on native R, start a clean session in a trusted project,
select the project library explicitly and keep the structured result.

```r
target <- renv::paths$library(project = getwd())
result <- renvvv::renv3_restore(
  args_restore = list(project = getwd(), library = target),
  binary_policy = "exact_or_newer", details = TRUE
)
result$status
lapply(result$packages, function(x)
  x[c("package", "requested_version", "actual_version", "origin",
      "acquisition", "outcome", "usability")])
```

The package name is `renvvv`. In the release used here,
`renv3_restore()` and `renvvv_restore()` share the same implementation.
For newer project discovery and restore entry points, check the
[installed version and guide](https://miguelrodo.github.io/renvvv/).

On a cluster with a renv-cache image, use the same runtime for restores
and analysis. For SIFs labelled `io.github.miguelrodo.r-packages=1`,
[automatic scratch binding](https://miguelrodo.github.io/apptainermjr/guide.html#automatic-r-package-storage)
is a separate layout. The label alone does not supply this CLI.

```bash
runtime="${SCRATCH:?Set SCRATCH}/renv/cytometry"
(umask 077 && mkdir -p "$runtime")
apptainermjr run --renv-runtime "$runtime" -- renv-cache-restore --development
apptainermjr rscript --renv-runtime "$runtime" -- 'library(flowCore)'
```

Development can reuse compatible newer packages. Review every deviation
before working with the data. A usable partial result can still change
the scientific result. Preserve the image digest, sessionInfo(), provider
report, lockfile checksum and package citations with the analysis.

For an archival run, start with a fresh project library, the pinned renv
and the recorded R, OS and Bioconductor versions. Use `renv::restore(prompt = FALSE)`
and verify `renv::status()`, Git revisions and the analysis tests. For the
Feature use `renv-cache-restore --restore` or set `RENVVV_BINARY_POLICY=exact`
at development startup. An explicit native `binary_policy = "exact"` also
requires checking the result. Provisioning skips the project's renv pin.
Keep snapshots as separate, reviewed changes.

## Change or remove providers

Set `RENVVV_PROVIDER_PROFILE=none` and unset `RENVVV_PROVIDER_URLS` to
disable extra providers. Remove personal repositories from startup settings
as well. To use another institution, set the profile to `custom` and supply
trusted comma-separated repository roots in `RENVVV_PROVIDER_URLS`. Use
`satvi` for the optional SATVI R-universe. Recreate the container when
changing container environment variables. A mirror must preserve origin.
A project pinned to a private Git revision still needs access or a verified
cache entry. Do not rewrite the lockfile to make that dependency disappear.

* [Policy, cache and recovery](https://miguelrodo.github.io/renvvv/articles/provisioning.html)
  and [provider discovery](https://miguelrodo.github.io/renvvv/articles/providers.html)
  are maintained on the renvvv site.
* Check the [hosted package list](https://satvilab.r-universe.dev/packages)
  and upstream Bioconductor indexes first. With maintainer access, check
  the [SATVI catalogue](https://github.com/SATVILab/r-binaries/blob/main/COVERAGE.md)
  before [requesting a missing binary](https://github.com/SATVILab/r-binaries/issues/new).
  Supply the package version, source URL and revision, R patch, Bioconductor
  release, OS, architecture and failed provider checks. Omit credentials,
  private lockfiles and patient data. Review licensing, checksums, builder
  and patch authors in the [build record](https://github.com/SATVILab/r-binaries).
* Cite the original packages with `citation("flowCore")` and the analogous
  command for each package. The [SATVI registry](https://github.com/SATVILab/SATVILab.r-universe.dev)
  records upstream authors, local contributions and differences from upstream.

## Reproduce the benchmark

[run.sh](run.sh) downloads public lockfiles pinned by commit and SHA-256.
Run from the checkout root with the tooling in the [CI workflow](../.github/workflows/restore-benchmark.yml)
in the corresponding official image. Run `bash benchmark/run.sh 3.16 small`
or `bash benchmark/run.sh 3.20 small`. Choose `flowCore` for the cytometry
dependency set, `COMPASS` for an exact cold and offline warm run of the
historical COMPASS hard dependencies, or `full` for all records except the pinned renv. The latter
can require additional system packages and access to Git repositories.

Each phase starts a new R process, project copy, download root and library.
Only the installed-package cache persists. The warm phase points both HTTP
proxies at a closed loopback port. The final exact retry can fetch missing
pins. Each phase checks the original and working lockfile checksums, installed
versions, namespace results and symlink destinations. The flowCore scope also
constructs a flowFrame. A missing or unusable package fails the check.
Timing covers the restore call, including discovery and load probes. The
compiled-source column counts source installs that produced a native
library under `libs/`. Earlier runs used the lock's NeedsCompilation
field, which can overcount pure R packages such as tidyselect 1.2.1. Review installer logs for mixed repositories
and failures before interpreting those numbers.

## Worked example on the pinned locks

[GitHub Actions on 12 December 2026](https://github.com/SATVILab/devcontainers/actions/runs/48961414412)
used the official amd64 images, renv 1.3.1 and
[renvvv 98ef46a](https://github.com/MiguelRodo/renvvv/commit/98ef46a21b74be9ff26302c107be1b5be9875121)
without SATVI providers. The small test restores crayon, digest, generics and
glue. It excludes 302 other ACS records and 346 StimGate records, including
the project renv pins. These single runs measure that subset only.

| Lock and R version | Phase | Seconds | Cache hits | Binary installs | Source installs | Native compilations | Deviations | Failures |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| [ACS 4.2.3 / 3.16](https://github.com/SATVILab/devcontainers/actions/runs/48961414412/job/150591256147) | Cold development | 8.02 | 0 | 4 | 0 | 0 | 3 | 0 |
| ACS | Warm offline | 2.13 | 4 | 0 | 0 | 0 | 3 | 0 |
| ACS | Exact retry | 17.25 | 1 | 0 | 3 | 2 | 0 | 0 |
| [StimGate 4.4.2 / 3.20](https://github.com/SATVILab/devcontainers/actions/runs/48961414412/job/150591256414) | Cold development | 5.96 | 0 | 4 | 0 | 0 | 2 | 0 |
| StimGate | Warm offline | 1.70 | 4 | 0 | 0 | 0 | 2 | 0 |
| StimGate | Exact retry | 11.03 | 2 | 0 | 2 | 2 | 0 | 0 |

The installer logs confirm four binary installs on each cold run.
Development used digest 0.6.39 instead of 0.6.37 and glue 1.8.1 instead
of 1.8.0. ACS also used generics 0.1.4 instead of 0.1.3. Exact retries
restored all the pins in scope and compiled digest and glue. Final cache
sizes were 2,955,300 and 2,594,898 bytes respectively. The original files
and working copies retained their checksums.

Separately, native Debian 13 x86_64 with R 4.5.3 and renv 1.3.1 used a
local test mirror of `R CMD INSTALL --build` archives, with SHA-256 and
matching repository origins. The four archives totalled 644,232 bytes.
The ACS sample took 17.48 s cold, 12.58 s warm and 10.42 s for an exact
retry using one additional 81,914-byte generics archive. StimGate took
13.90 s, 10.42 s and 7.23 s. Each cold run installed four binaries.
All warm requests hit cache. Only the ACS development run deviated
(generics 0.1.4). No failures or compilations occurred during restoration.
Building the mirror was separate. These test binaries were never published.
The native host differed from both locked R versions.

The SATVI image variant adds zero filesystem layers. See the
[image tests and byte counts](https://github.com/SATVILab/devcontainers/pull/20)
for the general image cost. Linux container checks do not establish WSL,
Codespaces persistence, cluster site policy, Windows or macOS coverage.
Use matching native packages for each OS and architecture. When an index
or compatible archive is missing, budget for source builds and system
dependencies. A missing historical provider cannot certify a distribution gap.

### Cytometry check

[The flowCore run](https://github.com/SATVILab/devcontainers/actions/runs/48961761909)
used the same two locks and tooling. All 11 namespaces loaded, the original
lockfiles passed checksum checks and each phase constructed a flowFrame
and checked the dimensions of its expression matrix. The set consists of
flowCore, BH, Biobase, BiocGenerics, cpp11, cytolib, matrixStats, Rcpp,
Rhdf5lib, RProtoBufLib and S4Vectors. The remaining 295 ACS and 339
StimGate records were outside this test.

| Lock | Phase | Seconds | Cache hits | Binaries | Sources | Native compilations | Deviations | Failures |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| [ACS](https://github.com/SATVILab/devcontainers/actions/runs/48961761909/job/150592358267) | Cold development | 42.70 | 0 | 11 | 0 | 0 | 4 | 0 |
| ACS | Warm offline | 9.33 | 11 | 0 | 0 | 0 | 4 | 0 |
| ACS | Exact retry | 41.68 | 7 | 0 | 4 | 2 | 0 | 0 |
| [StimGate](https://github.com/SATVILab/devcontainers/actions/runs/48961761909/job/150592358479) | Cold development | 54.42 | 0 | 11 | 0 | 0 | 2 | 0 |
| StimGate | Warm offline | 7.89 | 11 | 0 | 0 | 0 | 2 | 0 |
| StimGate | Exact retry | 30.89 | 9 | 0 | 2 | 1 | 0 | 0 |

Both runs kept the requested flowCore version (2.10.0 and 2.18.0,
respectively). Development selected Rcpp 1.1.2 and cpp11 0.5.5 on both,
plus BH 1.90.0-1 and matrixStats 1.5.0 on ACS. The final caches occupied
586,035,923 and 442,484,205 bytes including older versions from the
exact retry. No prewarmed cytometry layer is required.

### Native offline mirror

On Debian 13 amd64, R 4.5.3, the StimGate flowCore set was also built
locally from pinned sources. The resulting 11 test archives used 47,949,407
bytes. The source builds took 988 seconds summed across packages with
overlapping jobs, including 344 s for RProtoBufLib, 311 s for Rhdf5lib,
95 s for cytolib and 74 s for flowCore. These are build costs outside
the restore timings. Rhdf5lib initially failed to find zlib headers.
Providing the headers and library to configure fixed that prerequisite.

The test supplied the archives through a local custom repository with
BinaryOrigin and SHA256 fields. External HTTP requests used an unreachable
proxy. An initial attempt tried to install BiocManager before using the
local packages. After scoping the approved Bioconductor repository options,
the policy in [bfd7d97](https://github.com/MiguelRodo/renvvv/commit/bfd7d9707358417cb30ffcc5d9d43f7218b735b3)
installed 11 binaries in 62.13 s. A warm restart used 11 cache hits in
22.32 s. The exact retry used 11 cache hits in 25.21 s. There were no
source compilations during restoration, no deviations and no failures.
The final installed cache used 236,994,518 bytes. This tests native
transport and reuse with the historical package set on a different R series.

### Historical COMPASS pins

Run `bash benchmark/run.sh 3.16 COMPASS` or use `3.20` for StimGate.
This scope selects the entire hard dependency closure and checks scores
from COMPASS's bundled CR fit. It uses the [same historical snapshot
dates](../cytometry/restore.R) as the CytoML checks. Only exact CRAN
package and version pairs from matching Linux builds are eligible.
The offline phase starts with an empty library. Both phases use exact mode.

[The snapshot run](https://github.com/SATVILab/devcontainers/actions/runs/48967771024)
tested [the combined platform and retry fixes](https://github.com/MiguelRodo/renvvv/commit/b7702a39b69a4932ed180191429696bd9a2f1f61)
on the official amd64 images. Both COMPASS pins installed as binaries.
All four phases loaded every namespace, preserved both lockfile checksums
and produced five scores ranging from 0.02771429 to 0.4285714.
No package failed or deviated. This checks a saved fit. Fresh model fitting remains untested.

| Pin | Exact cold | Binaries | Source installs | Native builds | Offline warm | Hits | Cache bytes |
|---|---:|---:|---|---|---:|---:|---:|
| ACS 1.36.2 | 99.40 s | 64 | BiocManager, scales | 0 | 37.13 s | 66 | 101,625,519 |
| StimGate 1.44.0 | 87.36 s | 60 | lifecycle, bslib, vctrs | vctrs | 29.20 s | 63 | 94,538,610 |

[Without the dated indexes](https://github.com/SATVILab/devcontainers/actions/runs/48966978296),
the same pins took 264.30 and 211.77 s cold with 46 and 32 source
installs respectively. The snapshots reduced compilation without
changing the requested versions. See the [pin audit](https://github.com/SATVILab/r-binaries/blob/main/PINS.md)
for availability and the [separate R 4.6 compatibility experiment](https://github.com/SATVILab/SATVILab.r-universe.dev/issues/3)
for the newer upstream package.

For the FlowJo workspace use the [CytoML checks](../cytometry/README.md).
Set both `OMP_NUM_THREADS=1` and `OPENBLAS_NUM_THREADS=1` **before
starting R**. There is a material thread-dependent CD3+ count discrepancy
on the historical image. Compare populations with the saved reference
before using a different CPU, BLAS or threading configuration.

### Checking a complete historical library

Use `bash benchmark/run.sh 3.20 archive` for a cold native exact restore
and an independent check of every namespace with the tooling library
removed. Each probe uses a fresh R process and a disabled HTTP proxy
target. The probe accepts a recommended CRAN package in R's own library
only at its locked version. The diagnostic uses the pinned worker's
internal plan and a disposable library. It reports partial installations
even when native restore fails. Do not use it to update a working project.

For 3.16, the stable Linux pak feed no longer lists the locked 0.8.0.
The separate `archive-cran-pak` scope explicitly permits the checksummed
CRAN source for that same version and may compile native code. This
experiment changes transport and cannot certify recovery of the original
binary. Public runners also lack access to two private ACS Git pins.
No scope edits the historical lock. The staged `full` benchmark bootstraps
the project's own renv before timing each phase, independently of the worker.
