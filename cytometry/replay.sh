#!/usr/bin/env bash
# Verify an archived candidate independently of the current build recipe.
set -euo pipefail
case "$1" in
  3.16)
    sha=c2c5784d55b2b8bf0ea5fa1287b999464e99c75171ab33c204781ad28d46f12e
    id=7d5a7751ec5f680a4e85513714714b527718003d61ce497d0361f4f55b5f7459
    ;;
  3.20)
    sha=4a8d9004c703ecb50f53721652d0c0147cbdb7f6e742bfd2fbeea61dcc1991db
    id=1df543d19bd453948fc563959a81efdae4803d5647866e454b5c90196cfbd741
    ;;
  *) exit 2 ;;
esac
echo "$sha  cytometry.tar.gz" | sha256sum -c -
docker load -i cytometry.tar.gz
test "$(docker image inspect "cytometry:$1" --format '{{.Id}}')" = "sha256:$id"
mkdir -p fixture results
for file in manual.xml CytoTrol_CytoTrol_1.fcs; do
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/RGLab/flowWorkspaceData/cb0c7218b7259df031ba570621f2f3dca030a494/inst/extdata/$file" -o "fixture/$file"
done
run=(docker run --rm --network none -v "$PWD/fixture:/fixture:ro" -v "$PWD/results:/results")
# shellcheck disable=SC2016 # Dollar signs below are R column selectors.
"${run[@]}" "$id" Rscript --vanilla -e '
  packages <- read.csv("packages.csv", colClasses = "character")
  metadata <- do.call(rbind, lapply(packages$package, function(pkg) {
    lib <- find.package(pkg)
    d <- read.dcf(file.path(lib,"DESCRIPTION"))[1, ]
    data.frame(pkg, version = unname(d["Version"]),
               repository = unname(d["Repository"]), remote = unname(d["RemoteRepos"]),
               sha = unname(d["RemoteSha"]), built = unname(d["Built"]),
               native = length(list.files(file.path(lib, "libs"), pattern = "[.]so$")) > 0L)
  }))
  stopifnot(identical(packages$requested, metadata$version))
  write.csv(metadata, "/results/metadata.csv", row.names = FALSE)
  print(metadata[packages$acquisition != "binary", ], row.names = FALSE)
  print(sessionInfo())
'
# Require a stable result across fresh processes, including serial BLAS.
status=0
for mode in default serial; do
  env_args=()
  if [[ $mode == serial ]]; then env_args=(-e OMP_NUM_THREADS=1 -e OPENBLAS_NUM_THREADS=1); fi
  for trial in {1..4}; do
    label=$mode-$trial
    echo "Replaying $label"
    "${run[@]}" "${env_args[@]}" -e CYTOMETRY_REPORT="/results/$label.csv" \
      "$id" Rscript --vanilla validate.R 2>&1 | tee "results/$label.log" || status=1
    cmp results/default-1.csv "results/$label.csv" || status=1
  done
done
exit "$status"
