#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  3.16-flowsom)
    revision=CompACSCyTOFTCells/8ed33b304fc75c73010a5b1abdcfc5575c6e6865
    path=.devcontainer/renv/DataTidyACSCyTOFCytokinesTCells-flowsom_renv_profile/renv.lock
    checksum=9795fc72bd343e32b2398ad88afd1cd016b9e1960102b6c396f45df186837d57
    ;;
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
  *) exit 2 ;;
esac
export MAKEFLAGS=-j2 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
export R_LIBS_USER=/tmp/tools RENV_PATHS_ROOT=/tmp/state RENV_PATHS_CACHE=/tmp/cache
export RENV_CONFIG_CONSENT=TRUE RENV_CONFIG_AUTOLOADER_ENABLED=FALSE RENVVV_PROVIDER_PROFILE=none
mkdir /tmp/tools /tmp/restore /tmp/cache
cd /tmp/restore
curl -fsSL --retry 3 "https://raw.githubusercontent.com/SATVILab/$revision/$path" -o renv.lock
echo "$checksum  renv.lock" | sha256sum -c -
trap 'echo "$checksum  renv.lock" | sha256sum -c -' EXIT
Rscript --vanilla -e 'install.packages(c("renv","cli"), repos = "https://cloud.r-project.org")'
curl -fsSL --retry 3 https://github.com/MiguelRodo/renvvv/releases/download/v0.10.0/renvvv_0.10.0.tar.gz -o /tmp/tool.tar.gz
echo "f27286b9258af5e12fbedaf098424ef71b72a16a8871af94b7379e799cf8ce8d  /tmp/tool.tar.gz" | sha256sum -c -
R CMD INSTALL /tmp/tool.tar.gz
Rscript --vanilla /src/restore.R
echo "$checksum  renv.lock" | sha256sum -c -
cp -aL library /out/library
cp renv.lock /out/
du -sb /out/library
{
  printf 'Project source %s/%s\nLock SHA256 %s\n' "$revision" "$path" "$checksum"
  R --version | sed -n "1,2p"
  gcc --version | sed -n "1p"
  g++ --version | sed -n "1p"
  for key in CC CXX CXX11 CXX14 CXX17 CXXFLAGS; do
    echo "$key $(R CMD config "$key")"
  done
  grep -E '^(Package|Version|Built|git_branch|git_last_commit|License|Author):' /out/library/CytoML/DESCRIPTION
  # Hash the exact installed tree without timestamps. Recreate it from the image
  # for audit. No standalone package is uploaded or added to a repository.
  file="CytoML_$(awk '/^Version:/ {print $2}' /out/library/CytoML/DESCRIPTION).tar.gz"
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -C /out/library -cf - CytoML | gzip -n > "$file"
  wc -c "$file"
  sha256sum "$file"
} | tee /out/build.txt
