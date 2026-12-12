#!/usr/bin/env bash
set -euo pipefail

image=$1
r_version=$2
bioc_version=${3:-}
arch=${4:-$(docker image inspect --format '{{.Architecture}}' "$image")}
os=${5:-}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$root"/{bare,description,lockfile}
printf 'Package: witness\nVersion: 0.0.1\n' > "$root/description/DESCRIPTION"
printf '{"R":{"Version":"%s"},"Packages":{}}\n' "$r_version" > "$root/lockfile/renv.lock"
for layout in bare description lockfile; do
  docker run --rm --network none \
    -v "$root/$layout:/workspace:ro" -w /workspace \
    -e "EXPECTED_R=$r_version" -e "EXPECTED_BIOC=$bioc_version" \
    -e "EXPECTED_ARCH=$arch" -e "EXPECTED_OS=$os" \
    "$image" Rscript -e '
      stopifnot(!nzchar(Sys.getenv("RENVVV_PROVIDER_PROFILE")),
                !nzchar(Sys.getenv("RENVVV_PROVIDER_URLS")))
      machine <- switch(Sys.getenv("EXPECTED_ARCH"), amd64 = "x86_64", arm64 = "aarch64")
      stopifnot(identical(R.version$arch, machine))
      os <- system(". /etc/os-release && echo $ID-$VERSION_CODENAME", intern = TRUE)
      if (nzchar(Sys.getenv("EXPECTED_OS"))) stopifnot(os == Sys.getenv("EXPECTED_OS"))
      print(c(os, machine, R.version.string))
      stopifnot(as.character(getRversion()) == Sys.getenv("EXPECTED_R"))
      release <- Sys.getenv("EXPECTED_BIOC")
      if (nzchar(release)) {
        stopifnot(as.character(packageVersion("BiocVersion")[, 1:2]) == release,
                  requireNamespace("BiocManager", quietly = TRUE))
      } else {
        stopifnot(!requireNamespace("BiocVersion", quietly = TRUE))
      }
    '
done
