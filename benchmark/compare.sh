#!/usr/bin/env bash
# Execute both versions on the same runner, in new containers. Persistent
# writable state is private to one setup, never shared across versions.
set -euo pipefail
bioc=$1
lock=$(realpath "$2")
out=$PWD/comparison
mkdir -p "$out"
base=$(jq -er --arg v "$bioc" '.[] | select(.bioc==$v) | .base' images/r-versions.json)
sha256sum "$lock" > "$out/original.sha256"
cp /etc/os-release "$out/runner.txt"
lscpu >> "$out/runner.txt"
echo "$base" >> "$out/runner.txt"
echo 'setup,phase,elapsed_s,exit,cache_bytes' | tee "$out/times.csv"
prepare() {
  local setup=$1 revision=$2 dir=$3
  mkdir -p "$dir/src" "$dir/project"
  cp "$lock" "$dir/project/renv.lock"
  curl -fsSL --retry 1 "https://github.com/MiguelRodo/DevContainerFeatures/archive/$revision.tar.gz" |
    tar xz --strip-components=3 -C "$dir/src" --wildcards '*/src/renv-cache/*'
  cat > "$dir/src/Dockerfile" <<DOCKER
FROM $base
USER root
COPY . /tmp/feature/
RUN cd /tmp/feature && _REMOTE_USER=rstudio bash install.sh
DOCKER
  if [[ $setup == new ]]; then
    # Test the exact integration commit before the package release, using
    # only the image tool directory. Never install into the project.
    cat >> "$dir/src/Dockerfile" <<'PATCH'
RUN curl -fsSL --retry 1 https://github.com/MiguelRodo/renvvv/archive/da778e9c20696d1f482922cd19ecfba9b69f003b.tar.gz -o /tmp/tool.tar.gz && Rscript --vanilla -e 'lib <- dirname(readRDS("/usr/local/share/renv-cache/tools.rds")[["renvvv"]]); install.packages("/tmp/tool.tar.gz",lib=lib,repos=NULL,type="source"); stopifnot(packageVersion("renvvv",lib.loc=lib)=="0.10.3")'
PATCH
  fi
  docker build --progress=plain -t "restore-$setup:$bioc" "$dir/src" 2>&1 |tee "$out/$setup-build.log"
  sudo chown -R 1000:1000 "$dir/project"
}
measure() {
  local setup=$1 phase=$2 option=$3 dir=$4 duration=$5
  local begin status elapsed
  begin=$(date +%s)
  docker run --rm --user rstudio -e CI=false -e RENVVV_PROVIDER_PROFILE=none \
    -e OPENBLAS_NUM_THREADS=1 -e OMP_NUM_THREADS=1 -e RENV_CONFIG_CONSENT=TRUE \
    -v "$dir/project:/workspaces/project" -v "restore-$setup-$GITHUB_RUN_ID:/renv/runtime" \
    -v "$PWD/benchmark:/checks:ro" -w /workspaces/project "restore-$setup:$bioc" \
    bash -c 'start=$(date +%s)
      timeout --signal=INT -k 30 "$1" renv-cache-restore "$2"
      status=$?
      echo "restore_seconds=$(( $(date +%s) - start ))"
      Rscript --no-init-file --no-site-file /checks/inventory.R || exit 125
      echo "cache_bytes=$(du -sb /renv/runtime/cache | cut -f1)"
      exit "$status"' _ "$duration" "$option" >"$out/$setup-$phase.log" 2>&1 && status=0 || status=$?
  elapsed=$(( $(date +%s) - begin ))
  sha256sum -c "$out/original.sha256"
  cmp "$lock" "$dir/project/renv.lock"
  local logfile="$out/$setup-$phase.log"
  tail -n 12 "$logfile"
  grep -E '\[INFO\] Restore:|^Locked |^Different |^Error:|^Missing ' "$logfile" | tail -n 5 >> "$GITHUB_STEP_SUMMARY" || true
  if [[ $status == 125 ]] || ! grep -q '^Locked ' "$logfile"; then return 1; fi
  local wall bytes
  wall=$(sed -n 's/^restore_seconds=//p' "$logfile")
  bytes=$(sed -n 's/^cache_bytes=//p' "$logfile")
  echo "$setup,$phase,${wall:-$elapsed},$status,${bytes:-NA}" |tee -a "$out/times.csv"
}
for setup in new old; do
  dir=$(mktemp -d)
  case $setup in
    old) revision=b5b02e1bb198df701a09d8b1b0d4c2f5d803c9e7; option=--restore ;;
    new) revision=9f925297f8ec8023d3aeda982794cc4a3351360e; option=--development ;;
  esac
  prepare "$setup" "$revision" "$dir"
  measure "$setup" cold "$option" "$dir" 2700
  measure "$setup" rebuild "$option" "$dir" 1200
done
