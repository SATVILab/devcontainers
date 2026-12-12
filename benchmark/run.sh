#!/usr/bin/env bash
# Run inside the matching Bioconductor image, from the repository root.
set -euo pipefail
case "${1-}" in
  3.16)
    revision=CompACSCyTOFTCells/8ed33b304fc75c73010a5b1abdcfc5575c6e6865
    path=.devcontainer/renv/DataTidyACSCyTOFCytokinesTCells-main_renv_profile/renv.lock
    checksum=b4e4ecb67fdbe9c802088eeb5cb562dfa32f568b5d79b9241841ee81926e47ec
    ;;
  3.20)
    revision=Comp24StimGate/3c8376fbd7abbc45b0d2cf5c6debb70652140952
    path=renv.lock
    checksum=3b9d7f58c1294f8454ca60f7eeb7d074d55dfa73b56ee5de20fbd741babf7ff1
    ;;
  *) echo 'Use 3.16 or 3.20 and optionally a scope (small, flowCore, COMPASS, full, archive)' >&2; exit 2 ;;
esac
case "${2-small}" in
  archive|archive-cran-pak) packages=() ;;
  small) packages=(crayon digest generics glue) ;;
  flowCore) packages=(BH Biobase BiocGenerics cpp11 cytolib flowCore matrixStats Rcpp Rhdf5lib RProtoBufLib S4Vectors) ;;
  COMPASS) packages=(COMPASS) ;;
  full) packages=() ;;
  compare) packages=() ;;
  *) exit 2 ;;
esac
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
lock="$root/$1.lock"
curl --fail --location --retry 2 "https://raw.githubusercontent.com/SATVILab/$revision/$path" -o "$lock"
echo "$checksum  $lock" | sha256sum -c -
if [[ ${2-} == compare ]]; then bash benchmark/compare.sh "$1" "$lock"; exit; fi
export RENVVV_PROVIDER_PROFILE=none
mkdir "$root/cache"
echo 'lock,phase,policy,seconds,hits,binaries,sources,compiled_sources,deviations,failed,excluded'
status=0
steps=('cold exact_or_newer' 'warm exact_or_newer' 'retry exact')
if [[ ${2-} == COMPASS ]]; then steps=('cold exact' 'warm exact'); fi
if [[ ${2-} == archive-cran-pak ]]; then export ARCHIVE_CRAN_PAK=1; fi
if [[ ${2-} == archive* ]]; then
  export VERIFY_ARCHIVE=1 OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
  steps=('cold exact')
fi
for step in "${steps[@]}"; do
  read -r phase policy <<< "$step"
  Rscript --vanilla benchmark/restore.R "$lock" "$root/cache" "$policy" "$phase" "${packages[@]}" || status=1
done
du -sb "$root/cache"
exit "$status"
