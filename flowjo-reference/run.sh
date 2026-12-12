#!/usr/bin/env bash
set -euo pipefail
image=ghcr.io/satvilab/compacscytoftcells@sha256:330f534f04e1cc589a9ba95777a9a2985005fd085dbd64fe58969ee182598193
raw=https://raw.githubusercontent.com
project=SATVILab/CompACSCyTOFTCells/8ed33b304fc75c73010a5b1abdcfc5575c6e6865
validator=SATVILab/devcontainers/b130fe34a26e94466f304f06022fe5e1e889b15e
data=RGLab/flowWorkspaceData/cb0c7218b7259df031ba570621f2f3dca030a494
input=$(mktemp -d)
out=$PWD/reference-output
mkdir "$out"
echo "$image" > "$out/image.txt"
curl -fsSL --retry 3 "$raw/$validator/cytometry/validate.R" -o "$input/validate.R"
curl -fsSL --retry 3 "$raw/$project/.devcontainer/renv/DataTidyACSCyTOFCytokinesTCells-main_renv_profile/renv.lock" -o "$input/renv.lock"
(
  cd "$input"
  echo '840ad96032d9c883f4c29395b5158c5b998cb37b3d722979cefaec3c546bb9c2  validate.R' | sha256sum -c -
  echo 'b4e4ecb67fdbe9c802088eeb5cb562dfa32f568b5d79b9241841ee81926e47ec  renv.lock' | sha256sum -c -
  jq -r '.Packages[] | [.Package, .Version] | @tsv' renv.lock > requested.tsv
  # Only the public gating section applies. The archive has no transported
  # /opt/cytometry library. inspect.R verifies its own installed package set.
  sed -n '/^# Public CytoTrol control/,$p' validate.R > gates.R
  test -s gates.R
  for file in manual.xml CytoTrol_CytoTrol_1.fcs; do
    curl -fsSL --retry 3 "$raw/$data/inst/extdata/$file" -o "$file"
  done
)
docker pull --platform linux/amd64 "$image"
docker image inspect "$image" --format '{{.Id}} {{.Size}}' | tee -a "$out/image.txt"
docker run --rm --platform linux/amd64 --read-only --network none --tmpfs /tmp \
  -v "$input:/fixture:ro" -v "$PWD/flowjo-reference:/src:ro" -v "$out:/out" \
  -e HOME=/tmp -e CYTOMETRY_FIXTURE=/fixture -e CYTOMETRY_REPORT=/out/gates.csv \
  --workdir /tmp --entrypoint Rscript "$image" --vanilla /src/inspect.R 2>&1 | tee "$out/reference.log"
