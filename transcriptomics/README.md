# Transcriptomics environments

Use these Linux x86-64 R runtimes for a package comparison on the same inputs. Both start from the official Bioconductor image. The Docker build context contains the runtime recipe only. Mount your own project at /work. The image contains no study files.

| Series | R | Bioconductor | CRAN snapshot | vip | yardstick | XGBoost |
| --- | --- | --- | --- | --- | --- | --- |
| historical | 4.3.3 | 3.18 | 2025-06-09 | 0.4.1 | 1.3.2 | 1.7.11.1 |
| current | 4.6.2 | 3.24 | 2026-12-11 | 0.5.0 | 1.5.0 | 3.2.1.1 |

Historical refers to the analysis dependencies. Both images include recent projr and renv for running local builds. Use the published image digest for exact reuse. Additional package sources can change over time. The build checks the versions of key analysis packages and tests namespace loading without network access. See /opt/transcriptomics/packages.csv for the installed versions.

## Build and publish

From the repository root, run `bash transcriptomics/build.sh historical local/transcriptomics:historical` or substitute current. To publish, dispatch [Transcriptomics R environments](https://github.com/SATVILab/devcontainers/actions/workflows/transcriptomics.yml) on main and choose a series. The build publishes to ghcr.io/satvilab/devcontainers-main with a tag derived from the series, run ID and attempt. The job summary includes the immutable digest.

## Run

Set IMAGE to the full digest reference from a successful job. Bind a project directory and supply a command explicitly.

```bash
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/work" -w /work --entrypoint Rscript "$IMAGE" --vanilla -e 'sessionInfo()'
apptainer pull transcriptomics.sif "docker://$IMAGE"
apptainer exec --cleanenv --containall --bind "$PWD:/work" --pwd /work \
  transcriptomics.sif Rscript --vanilla -e 'sessionInfo()'
```

Use separate user libraries for the two R series or keep the site libraries read-only. Apptainer needs registry access only during the initial pull.
