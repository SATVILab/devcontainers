#!/usr/bin/env bash
set -euo pipefail
version=${1:?Bioconductor release required}
base=$(jq -er --arg v "$version" '.[] | select(.bioc == $v) | .base' images/r-versions.json)
tag="cytometry:$version"
mkdir -p out fixture
docker run --rm --platform linux/amd64 -v "$PWD/cytometry:/src:ro" -v "$PWD/out:/out" \
  "$base" bash /src/install.sh 2>&1 | tee restore.log
cp cytometry/validate.R out/
docker build --platform linux/amd64 -t "$tag" --build-arg BASE="$base" -f cytometry/Dockerfile out
for file in manual.xml CytoTrol_CytoTrol_1.fcs; do
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/RGLab/flowWorkspaceData/cb0c7218b7259df031ba570621f2f3dca030a494/inst/extdata/$file" -o "fixture/$file"
done
docker run --rm --network none -v "$PWD/fixture:/fixture:ro" "$tag" \
  Rscript --vanilla validate.R 2>&1 | tee validation.log
docker image inspect "$tag" --format '{{.Id}} {{.Size}}' | tee image.txt
echo "$base" >> image.txt
docker save "$tag" | gzip -1 > cytometry.tar.gz
sha256sum cytometry.tar.gz | tee SHA256SUMS
