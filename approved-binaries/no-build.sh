#!/bin/sh
set -eu
mkdir -p /tmp/cache /tmp/block
for name in cc gcc c++ g++ clang clang++ make gfortran; do
  printf '%s\n' '#!/bin/sh' 'echo invoked >>/tmp/attempted-build' 'exit 71' > "/tmp/block/$name"
  chmod +x "/tmp/block/$name"
done
export PATH="/tmp/block:$PATH"
export MAKE=/tmp/block/make
export R_MAKEVARS_USER=/tmp/Makevars
printf '%s\n' 'CC=/tmp/block/cc' 'CXX=/tmp/block/c++' 'FC=/tmp/block/gfortran' > "$R_MAKEVARS_USER"
Rscript --vanilla "$1"
if test -e /tmp/attempted-build; then
  cat /tmp/attempted-build >&2
  exit 1
fi
