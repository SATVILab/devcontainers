#!/usr/bin/env bash
# Run in a disposable offline copy of the archived image. Only evidence leaves it.
set -euo pipefail
file=/tmp/CytoML_2.18.3.tar.gz
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -C library -cf - CytoML | gzip -n > "$file"
echo "3121c144cb9ab168b277eb77be3fea05642ab34803d5fcc4e9045c473907367a  $file" | sha256sum -c -
wc -c "$file"
sha256sum "$file"
mv library/CytoML /tmp/original
mkdir /tmp/fresh
R CMD INSTALL -l /tmp/fresh "$file"
Rscript --vanilla -e '
  .libPaths(c("/tmp/fresh", .libPaths()))
  library(CytoML)
  stopifnot(find.package("CytoML") == "/tmp/fresh/CytoML", packageVersion("CytoML") == "2.18.3")
'
# Use the original mount path for the embedded validator's path assertions.
mv /tmp/fresh/CytoML library/
CYTOMETRY_REPORT=/results/reinstalled.csv Rscript --vanilla /checks/reference.R
cmp /results/serial-1.csv /results/reinstalled.csv
