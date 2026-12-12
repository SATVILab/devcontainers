#!/usr/bin/env bash
# Apply the validated runtime even to archives created before the image defaults.
set -euo pipefail
exec docker run --rm --network none -e OPENBLAS_NUM_THREADS=1 -e OMP_NUM_THREADS=1 "$@"
