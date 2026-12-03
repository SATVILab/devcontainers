#!/usr/bin/env bash
set -euo pipefail

image=$1
r_version=$2
bioc_version=${3:-}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$root"/{bare,description,lockfile}
printf 'Package: witness\nVersion: 0.0.1\n' > "$root/description/DESCRIPTION"
printf '{"R":{"Version":"%s"},"Packages":{}}\n' "$r_version" > "$root/lockfile/renv.lock"
for layout in bare description lockfile; do
  docker run --rm --network none \
    -v "$root/$layout:/workspace:ro" -w /workspace \
    -e "EXPECTED_R=$r_version" -e "EXPECTED_BIOC=$bioc_version" \
    "$image" Rscript --vanilla -e '
      stopifnot(as.character(getRversion()) == Sys.getenv("EXPECTED_R"))
      release <- Sys.getenv("EXPECTED_BIOC")
      if (nzchar(release)) {
        stopifnot(as.character(BiocManager::version()) == release)
      } else {
        stopifnot(!requireNamespace("BiocVersion", quietly = TRUE))
      }
    '
done
