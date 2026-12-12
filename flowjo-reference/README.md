# Historical FlowJo reference

[The archived project image](https://github.com/SATVILab/CompACSCyTOFTCells/actions/runs/48806742112/job/150059038129)
**cannot provide an independent CytoML result**. The [offline inventory](https://github.com/SATVILab/devcontainers/actions/runs/48965834905)
found no installed CytoML, flowCore, flowWorkspace, cytolib, ncdfFlow or ggcyto
in the image, including its renv cache. No gating took place. A successful
inventory job with `CytoML absent` is evidence of this gap only.

| Measurement | Result |
| --- | --- |
| Project revision | `8ed33b304fc75c73010a5b1abdcfc5575c6e6865` |
| Image index digest | `sha256:330f534f04e1cc589a9ba95777a9a2985005fd085dbd64fe58969ee182598193` |
| Runtime | Linux amd64, R 4.2.3, Bioconductor 3.16 |
| Docker image size | 5,919,609,165 bytes |
| Records in the DataTidyACSCyTOFCytokinesTCells main profile | 306 |
| Installed directories matching locked names | 179, including 13 under /renv |
| Distinct locked names found | 114 |
| Names with a matching version | 29 |

These are inventory matches only. The count does not verify Git revisions,
dependency constraints or loadability. The [fresh installation test](https://github.com/SATVILab/devcontainers/pull/23)
uses the original FlowJo and historical R reference counts and repeats the
analysis offline. See its [public control and tolerance notes](https://github.com/SATVILab/devcontainers/blob/b130fe34a26e94466f304f06022fe5e1e889b15e/cytometry/fixture.md).

## Reproduce the inspection

Run `bash flowjo-reference/run.sh` from the repository root on Linux amd64
with Docker, curl, jq and sha256sum, or dispatch **Historical FlowJo reference**.
The script verifies the profile lockfile and validation script against
pinned checksums. The image runs read-only, offline and without its startup
scripts. The inventory searches for installed R package metadata on the
image filesystem. A temporary library links existing packages, preferring
matching versions. No package is installed or restored.

The `reference-output` directory contains the digest, log, inventory and
status. If CytoML is present, the job loads its namespace and runs the same
public gating section as the fresh installation, with its own package
inventory in place of the fresh image's library check. A successful gating
run also records the counts, gate geometry and R session. Loading or gating
errors fail the job. CI retains only these small reports for 30 days.
