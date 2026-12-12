#!/usr/bin/env bash
set -euo pipefail
profile=${1:?Select 3.16, 3.16-flowsom or 3.20}
version=${profile%-flowsom}
base=$(jq -er --arg v "$version" '.[] | select(.bioc == $v) | .base' images/r-versions.json)
tag="cytometry:$profile"
mkdir -p out fixture
docker run --rm --platform linux/amd64 -v "$PWD/cytometry:/src:ro" -v "$PWD/out:/out" \
  "$base" bash /src/install.sh "$profile" 2>&1 | tee restore.log
cp cytometry/validate.R cytometry/replay/reference.R out/
docker build --platform linux/amd64 -t "$tag" --build-arg BASE="$base" -f cytometry/Dockerfile out
for file in manual.xml CytoTrol_CytoTrol_1.fcs; do
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/RGLab/flowWorkspaceData/cb0c7218b7259df031ba570621f2f3dca030a494/inst/extdata/$file" -o "fixture/$file"
done
run=(bash cytometry/serial.sh -v "$PWD/fixture:/fixture:ro" -v "$PWD/out:/out")
"${run[@]}" -e CYTOMETRY_REPORT=/out/gates.csv "$tag" \
  Rscript --vanilla reference.R 2>&1 | tee validation.log
"${run[@]}" -e CYTOMETRY_REFERENCE=/out/gates.csv "$tag" \
  Rscript --vanilla reference.R 2>&1 | tee -a validation.log
docker image inspect "$tag" --format '{{.Id}} {{.Size}}' | tee image.txt
echo "$base" >> image.txt
# The additional FlowSOM profile is a check, do not duplicate the base archive.
if [[ "$profile" == 3.16-flowsom || ${SAVE_IMAGE:-true} != true ]]; then exit 0; fi
docker save "$tag" | gzip -1 > cytometry.tar.gz
sha256sum cytometry.tar.gz | tee SHA256SUMS
