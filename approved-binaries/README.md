# Selected binary prewarming

The main devcontainer build sets `RENVVV_PROVIDER_PROFILE=satvi` and
`RENVVV_PROVIDER_SATVI_URLS=https://satvilab.r-universe.dev`. Override it using `RENVVV_PROVIDER_URLS`
with another R repository or a comma-separated list. Use `RENVVV_PROVIDER_PROFILE=auto`
with no override to omit the institutional R repository.
The versioned GitHub Release catalogue has its own input. A release page
is not an R repository.

There is **no default release catalogue** while
[the staging repository](https://github.com/SATVILab/r-binaries) is private.
Keep its files private pending separate approval. The prebuilt image tags
and the bare R base-image catalogue do not change.

### Rebuild with an approved release catalogue

Adding reviewed locks enables image prewarming even when
`RENVVV_RELEASE_CATALOGUE` is empty. In that case only the ordinary
upstream and configured R repositories are used. With neither additional
locks nor a catalogue, only the original smoke lock is prewarmed. Set
`RENVVV_PROVIDER_PROFILE=none` to skip this optional step entirely. Only
use a trusted, public schema-1 JSON catalogue. Never provide a token in a
build argument. For local review, put a catalogue at
`.devcontainer/releases.json` and set the variable to
`/inputs/releases.json`. A local catalogue still points to public assets.

1. Copy each matching reviewed lock to `.devcontainer/locks/<name>/renv.lock`.
   Include only locks for this image's R patch and Bioconductor release.
   Anything installed in a published image needs redistribution review.
2. For release assets, supply the catalogue and rebuild the single project configuration.

   ```sh
   export RENVVV_RELEASE_CATALOGUE=/inputs/releases.json
   devcontainer build --workspace-folder . --no-cache
   ```

3. Review the selected asset URLs and hashes and the per-package versions
   and acquisition methods in the build log. A selected download alone does
   not prove installation. Look for `binary` or `cache`. Missing matches
   retain the ordinary exact prewarm path, which can compile from source.
   Each lock gets an exact pass first. By default a relaxed follow-up can
   add alternatives for missing packages to the image cache. Set
   `RENVVV_PREWARM_RELAXED=false` to request only exact entries. The log
   counts exact matches, deviations and unresolved packages, with requested
   and actual versions. Either mode keeps useful partial results. Configuration,
   integrity and permission errors still stop the build. A warm cache cannot
   establish reproducibility. Verify the original locks remain unchanged and
   test a clean project with `renv-cache-restore --restore`.

Use a versioned HTTPS URL in place of the local path for shared builds.
GitHub repository variables with these same names configure the existing
prebuild job. When a catalogue changes at a stable URL, rebuild without the
Docker cache. The BuildKit step reads the inputs without copying them into
the image. The temporary provisioning tools are isolated from project pins.
The Feature retains its normal smoke lock and runtime setup.

Keep `/renv/cache` visible to Docker, Codespaces or Apptainer. Mount a
separate writable `/renv/runtime` per incompatible environment. Changing a
profile at runtime cannot remove packages already baked into the image.
Rebuild with `RENVVV_PROVIDER_PROFILE=none` to disable optional providers.

### Disposable Linux test

Run from the repository root on an x86-64 Docker runner.

```sh
bash approved-binaries/check.sh
# With the output directory of the producer's fixture.py for the same image:
bash approved-binaries/check.sh /path/to/review
```

The [test](../.github/workflows/approved-binaries.yml) builds one small
native package on a digest-pinned R 4.5.3 image. The second command instead
consumes the producer's disposable stage. It simulates only GitHub asset
transport with local bytes. A mismatched architecture must be rejected.
The consumer runs with no network and blocked compilers. A fresh non-root
process then restores from the image cache, loads the DLL and exercises its
function. The test publishes nothing. The final test image contains no
catalogue, mock or release archive.

### Remote lockfiles without a Dockerfile

The planned `r-packages` Feature v1 will also support an image and one
`devcontainer.json` with remote inputs. Wait for its release before using
this example. Replace the sample repository, commit and path with a
public lockfile matching the selected image.

```json
{
  "image": "bioconductor/bioconductor_docker:RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363",
  "features": {
    "ghcr.io/miguelrodo/devcontainerfeatures/r-packages:1": {
      "repositories": "owner/project@0123456789abcdef0123456789abcdef01234567:analysis/renv.lock",
      "relaxedPrewarm": false
    }
  }
}
```

Use comma-separated `owner/repo[@40hex][:path/to/renv.lock]` entries.
Omitting the path selects the root `renv.lock`. Omitting the commit uses
HEAD, which can change. The example requests exact warming only. To enable
reviewed GitHub assets, also set the optional `releaseCatalogue` Feature
option to a trusted public HTTPS catalogue URL.

### Image provisioning tools

The main R 4.6.2 image includes the upstream pak 0.11.2 Linux binary
and an isolated, read-only [cache-aware renv engine](https://github.com/rstudio/renv/commit/1ca554e79ff7d075de9742ad777ce3f698098f6e)
under `RENVVV_TOOL_DIR`. These tools are available for eligible operations
in sessions that can see the site tools. Projects keep their own renv pins.
Do not add the engine directory to project library paths.

Automatic use requires a renvvv version that selects this engine. The
existing renv-cache Feature retains its own defaults. To exercise the
engine with its older renvvv 0.9.0, use the following settings for a
single session with the preinstalled tools available.

```r
options(renvvv.pak_renv_ref = "1ca554e79ff7d075de9742ad777ce3f698098f6e",
        renvvv.provision_renv = TRUE)
# Pass backend = "auto" to an eligible renvvv call.
```

Use `backend = "native"` or set `RENV_CONFIG_PAK_ENABLED=FALSE` to
opt out. Explicit binary-policy warming still uses native renv to
preserve the selected archive. The image does not change project
activation files or invoke package updates when a workspace opens.
