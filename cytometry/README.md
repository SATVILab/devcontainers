# Reproduce a historical CytoML workspace

**Use the [single-thread launcher](serial.sh) for the retained images.**
The original ACS image gave incorrect counts on one Intel Xeon 6975P-C
runner with default math library settings. Four runs gave 41,930 CD3+
events. All eight runs with both `OPENBLAS_NUM_THREADS=1` and
`OMP_NUM_THREADS=1` gave 54,483, matching the StimGate calculation.
See the [same-image comparison](https://github.com/SATVILab/devcontainers/actions/runs/48967504786/job/150610552064).
The settings must be applied before starting R. They do not establish
which underlying library caused the discrepancy. Do not interpret results
from previous default-thread runs without comparing gates again.

The [validation workflow](../.github/workflows/cytometry.yml) uses the
pinned Linux amd64 [official Bioconductor bases](../images/r-versions.json).
Run a candidate in a fresh checkout from the repository root with Bash,
Docker, jq, curl and the GNU checksum tools.

```bash
bash cytometry/test.sh 3.16
```

Choose one profile per checkout. The script writes `out/`, `fixture/`,
logs and, for the main profiles, a compressed Docker archive. PR checks
always perform a fresh restore but skip the large archives. Only a manual
workflow run uploads verified candidate images. The workflow never pushes
a registry image or creates a package release.

| Profile | Lockfile | R | OS | CytoML | Hard dependencies including CytoML |
| --- | --- | --- | --- | --- | ---: |
| `3.16` | [ACS main](https://github.com/SATVILab/CompACSCyTOFTCells/blob/8ed33b304fc75c73010a5b1abdcfc5575c6e6865/.devcontainer/renv/DataTidyACSCyTOFCytokinesTCells-main_renv_profile/renv.lock) | 4.2.3 | Ubuntu jammy | 2.10.0 | 71 |
| `3.16-flowsom` | [ACS FlowSOM](https://github.com/SATVILab/CompACSCyTOFTCells/blob/8ed33b304fc75c73010a5b1abdcfc5575c6e6865/.devcontainer/renv/DataTidyACSCyTOFCytokinesTCells-flowsom_renv_profile/renv.lock) | 4.2.3 | Ubuntu jammy | 2.10.0 | 71 |
| `3.20` | [StimGate](https://github.com/SATVILab/Comp24StimGate/blob/3c8376fbd7abbc45b0d2cf5c6debb70652140952/renv.lock) | 4.4.2 | Ubuntu noble | 2.18.3 | 73 |

Only three of the seven historical locks contain CytoML. The ACS profiles
differ here in ggplot2 and scales. Both require the same pinned Git commit
of Matrix. Main pins Git revisions of ggplot2 and scales too. The other
four ACS profiles are outside this test.

## What the check establishes

[install.sh](install.sh) downloads the original public lock and verifies
its SHA-256 before and after restoration. [restore.R](restore.R) follows
the recorded Depends, Imports, LinkingTo and Requirements, excluding R and
base packages. An empty library and cache are used for each candidate.
The separate builder tooling is outside the project library. This exercise
does not restore suggested packages, unrelated records or the project's
renv bootstrap. No SATVI binary service is needed.

This test pins [renvvv 0.10.0](https://github.com/MiguelRodo/renvvv/releases/tag/v0.10.0)
by SHA-256. It calls that release's internal archive planner with the exact
policy, then uses one native `renv::restore(strict = TRUE)` transaction
against a temporary plan. Package selection covers just the recorded
dependencies. Recheck the internal planner when changing tooling versions.
A failure discards the disposable library. This avoids rebuilding successful
binaries as source during broader recovery retries.

The planner checks the matching image repository and CRAN binaries.
It also tries a dated Posit snapshot for exact CRAN records with matching
origin. Git records must retain their SHA. An exact source install builds
only the requested version when no eligible binary is selected. See
`restore.log` for transport and compilation, `out/packages.csv` for
requested and actual versions and `out/build.txt` for compiler, revision
and installed CytoML archive checksums. The checksum describes the
installed package directory with normalized tar metadata. No standalone
package archive is published.

These archive digests can be recomputed from the image. For example,

```bash
docker run --rm --network none cytometry:3.20 bash -o pipefail -c '
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -C /opt/cytometry/library -cf - CytoML | gzip -n | sha256sum'
```

The image receives a copy of the selected library with cache links
dereferenced. Two offline R processes load the public control in the
[fixture protocol](fixture.md), check the hierarchy and compare event
membership. `out/gates.csv` records all counts and differences. Review
those differences before interpreting scientific results, even when
the two fresh processes agree exactly. The [reference check](replay/reference.R)
requires exact agreement at all 24 nodes with the independent ACS main and
StimGate calculations from the initial run. Both calculations matched ten
historical R counts and two FlowJo counts exactly. The maximum absolute
difference from FlowJo in parent fractions was 0.0028393. The initial
[FlowSOM failure](https://github.com/SATVILab/devcontainers/actions/runs/48966609136/job/150607710917)
also gave 41,930 CD3+ events. Its unchanged [fresh rerun](https://github.com/SATVILab/devcontainers/actions/runs/48966609136/job/150609561959)
matched all 24 counts. A passing repeat alone cannot guarantee that earlier
analysis results are safe.

## Recover a retained candidate

Download the [ACS image](https://github.com/SATVILab/devcontainers/actions/runs/48966609136/artifacts/16613473289)
or [StimGate image](https://github.com/SATVILab/devcontainers/actions/runs/48966609136/artifacts/16612784461)
from [the pinned run](https://github.com/SATVILab/devcontainers/actions/runs/48966609136).
These artifacts expire on 12 March 2027. Extract the ZIP in a fresh checkout.
Run `bash cytometry/replay/replay.sh 3.16` or `bash cytometry/replay/replay.sh 3.20` to
verify the archive SHA-256, image ID, original lock checksum, package and
Git revisions. The [replay workflow](../.github/workflows/cytometry-replay.yml)
requires the supported serial runs to pass and compares Haswell when
available. It also probes the unsupported original defaults and warns
if they reproduce the known ACS discrepancy. Any new mismatch fails. On StimGate it verifies
the upstream source digest and re-installs the normalized CytoML binary
into an empty library in a disposable offline container. Only logs and
metadata leave that container.

For manual recovery use the commands below. A separate `evidence-*` artifact
contains logs and CSVs. Save the archive, checksum and evidence together
before the CI retention deadline. The workflow requests 90 days, subject
to the repository's retention limit. The additional FlowSOM check avoids
storing a duplicate base.

```bash
sha256sum -c SHA256SUMS
docker load -i cytometry.tar.gz
tag=cytometry:3.16
test "$(docker image inspect --format '{{.Id}}' "$tag")" = "$(awk 'NR == 1 {print $1}' image.txt)"
bash cytometry/serial.sh "$tag" Rscript --vanilla -e 'library(CytoML); sessionInfo()'
```

Set `tag=cytometry:3.20` for StimGate. The two public files are external
to the image. Repeat the validation using the following commands.

```bash
mkdir -p fixture
for file in manual.xml CytoTrol_CytoTrol_1.fcs; do
  curl -fsSL "https://raw.githubusercontent.com/RGLab/flowWorkspaceData/cb0c7218b7259df031ba570621f2f3dca030a494/inst/extdata/$file" -o "fixture/$file"
done
bash cytometry/serial.sh -v "$PWD/fixture:/fixture:ro" -v "$PWD/cytometry/replay:/checks:ro" "$tag" Rscript --vanilla /checks/reference.R
```

Before any wider distribution, review the source and licensing of each
component, linked libraries, offer of corresponding sources, build
provenance, scientific differences and missing upstream binaries with
[SATVILab/r-binaries#2](https://github.com/SATVILab/r-binaries/issues/2).
