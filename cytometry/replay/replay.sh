#!/usr/bin/env bash
# Verify an archived candidate independently of the current build recipe.
set -euo pipefail
case "$1" in
  3.16)
    lock=b4e4ecb67fdbe9c802088eeb5cb562dfa32f568b5d79b9241841ee81926e47ec
    sha=c2c5784d55b2b8bf0ea5fa1287b999464e99c75171ab33c204781ad28d46f12e
    id=7d5a7751ec5f680a4e85513714714b527718003d61ce497d0361f4f55b5f7459
    ;;
  3.20)
    lock=3b9d7f58c1294f8454ca60f7eeb7d074d55dfa73b56ee5de20fbd741babf7ff1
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
run+=(-v "$PWD/cytometry/replay:/checks:ro")
echo "$lock  renv.lock" | "${run[@]}" -i "$id" sha256sum -c -
"${run[@]}" "$id" bash -ec '
  lscpu
  env | grep -E "^(OMP_|MKL_|OPENBLAS_)" || true
  Rscript --vanilla /checks/audit.R
' | tee results/audit.log
# Serial is the supported profile. The original ACS image showed large,
# CPU-dependent gating differences with the implicit thread count.
for mode in serial haswell default; do
  env_args=(-e OMP_NUM_THREADS=1 -e OPENBLAS_NUM_THREADS=1)
  if [[ $mode == haswell ]]; then
    grep -qw avx2 /proc/cpuinfo || continue
    env_args+=(-e OPENBLAS_CORETYPE=Haswell)
  elif [[ $mode == default ]]; then
    env_args=()
  fi
  for trial in {1..4}; do
    label=$mode-$trial
    echo "Replaying $label"
    if ! "${run[@]}" "${env_args[@]}" -e OPENBLAS_VERBOSE=2 -e CYTOMETRY_REPORT="/results/$label.csv" \
        "$id" Rscript --vanilla /checks/reference.R 2>&1 | tee "results/$label.log"; then
      # Keep the original unsupported-mode regression visible. Any other
      # failure, including a new mismatch, still fails this workflow.
      if [[ $mode == default && $1 == 3.16 ]] &&
          grep -Eq '/not debris/singlets/CD3[+] +54737 +54488 +41930' "results/$label.log" &&
          grep -Fq 'all(delta <= 0.003) is not TRUE' "results/$label.log"; then
        echo "::warning::$label reproduced the unsafe ACS default (CD3+ 41930). Use serial settings."
        continue
      fi
      exit 1
    fi
    cmp results/serial-1.csv "results/$label.csv"
  done
done
if [[ $1 == 3.20 ]]; then
  url=https://bioconductor.org/packages/3.20/bioc/src/contrib/CytoML_2.18.3.tar.gz
  echo "$url" | tee results/source.txt
  curl -fsSL --retry 3 "$url" -o upstream.tar.gz
  echo "8d9eb04679cded746cb138e548673231f7f801310561a569f227db7f2acbcebe  upstream.tar.gz" | sha256sum -c -
  sha256sum upstream.tar.gz | tee -a results/source.txt
  tar xOf upstream.tar.gz CytoML/DESCRIPTION | grep -E '^(Package|Version|git_last_commit|License):' | tee -a results/source.txt
  "${run[@]}" -e OMP_NUM_THREADS=1 -e OPENBLAS_NUM_THREADS=1 "$id" \
    bash /checks/reinstall.sh 2>&1 | tee results/reinstall.log
fi
