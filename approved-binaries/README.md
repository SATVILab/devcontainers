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

Leave `RENVVV_RELEASE_CATALOGUE` empty to disable release downloads. Only
use a trusted, public schema-1 JSON catalogue. Never provide a token in a
build argument. For local review, put a catalogue at
`.devcontainer/releases.json` and set the variable to
`/inputs/releases.json`. A local catalogue still points to public assets.

1. Copy each matching reviewed lock to `.devcontainer/locks/<name>/renv.lock`.
   Include only locks for this image's R patch and Bioconductor release.
   Anything installed in a published image needs redistribution review.
2. Supply the catalogue and rebuild the single project configuration.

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
