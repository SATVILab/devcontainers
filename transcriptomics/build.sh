#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case "$1" in
  historical) base=RELEASE_3_18@sha256:8c131494af2c1a4a8ff16656ac486e72fd0d1b135d4c06e54f17bf63cd3b86a3 ;;
  current) base=RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363 ;;
  *) exit 2 ;;
esac
docker build --platform linux/amd64 --build-arg BASE="bioconductor/bioconductor_docker:$base" \
  --build-arg SERIES="$1" -t "$2" .
docker run --rm --network none --entrypoint Rscript "$2" --vanilla -e '
  library(projr)
  library(DESeq2)
  library(caret)
  library(ggpubr)
  library(sva)
  library(xgboost)
  library(SHAPforxgboost)
  library(fastshap)
  library(vip)
  library(yardstick)
  stopifnot(nzchar(Sys.which("git")))
  print(sessionInfo())'
