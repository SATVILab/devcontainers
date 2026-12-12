#!/usr/bin/env bash
set -euo pipefail
case "$BIOCONDUCTOR_VERSION" in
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
export R_LIBS_USER=/tmp/tools RENV_PATHS_ROOT=/tmp/state RENV_PATHS_CACHE=/tmp/cache
export RENV_CONFIG_CONSENT=TRUE RENV_CONFIG_AUTOLOADER_ENABLED=FALSE RENVVV_PROVIDER_PROFILE=none
mkdir /tmp/tools /tmp/restore /tmp/cache
cd /tmp/restore
curl -fsSL --retry 3 "https://raw.githubusercontent.com/SATVILab/$revision/$path" -o renv.lock
echo "$checksum  renv.lock" | sha256sum -c -
trap 'echo "$checksum  renv.lock" | sha256sum -c -' EXIT
Rscript --vanilla -e 'install.packages(c("renv","cli"), repos = "https://cloud.r-project.org")'
curl -fsSL --retry 3 https://github.com/MiguelRodo/renvvv/archive/bfd7d9707358417cb30ffcc5d9d43f7218b735b3.tar.gz -o /tmp/tool.tar.gz
R CMD INSTALL /tmp/tool.tar.gz
Rscript --vanilla /src/restore.R
echo "$checksum  renv.lock" | sha256sum -c -
cp -aL library /out/library
cp renv.lock /out/
du -sb /out/library
