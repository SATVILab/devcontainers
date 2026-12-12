#!/usr/bin/env bash
# Optional argument is the output directory of r-binaries' fixture.py.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
inputs=$(mktemp -d)
trap 'rm -rf "$inputs"' EXIT
mkdir "$inputs/renv-fixture"
cp "$here/renv.lock" "$inputs/renv-fixture/"
cp "$here/../.devcontainer/"{prewarm,install-tools}.R "$inputs/"
cp "$here/"{Dockerfile,cold.R,no-build.sh} "$inputs/"
image="approved-fixture:$$"
docker build --target tooling -t "$image-tools" "$inputs"
if [[ $# == 0 ]]; then
  docker run --rm --network none -v "$here:/test:ro" -v "$inputs:/review" \
    "$image-tools" Rscript --vanilla /test/fixture.R
else
  cp "$1/releases.json" "$1"/tinyindex_*.tar.gz "$inputs/"
fi
docker build --progress=plain -t "$image" "$inputs"
docker run --rm --network none --user 65534:65534 -e HOME=/tmp -w /tmp \
  -v "$here:/test:ro" "$image" sh /test/no-build.sh /test/offline.R
docker image inspect --format='Baked image bytes {{.Size}}' "$image"
docker run --rm --network none "$image" du -sb /renv/cache
