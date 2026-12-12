#!/usr/bin/env bash
set -euo pipefail

version=$(jq -er .r <<< "$ENTRY")
base=$(jq -er .base <<< "$ENTRY")
bioc=$(jq -er .bioc <<< "$ENTRY")
os=$(jq -er .os <<< "$ENTRY")
platform=$(jq -er .platform <<< "$ENTRY")
arch=${platform#linux/}
tag="r-$version${bioc:+-bioc-$bioc}"
mkdir -p images/out
for variant in general satvi; do
  suffix=
  if [[ $variant == satvi ]]; then suffix=-satvi; fi
  image="satvi-r:$tag$suffix-$arch"
  docker buildx build --platform "$platform" --load -t "$image" \
    --target "$variant" --build-arg "BASE_IMAGE=$base" images
  layers=$(docker image inspect --format '{{json .RootFS.Layers}}' "$image")
  if [[ $variant == general ]]; then
    general_layers=$layers
    docker image inspect --format '{{.Size}}' "$image" > "images/out/$tag-$arch.bytes"
    echo "$image size $(<"images/out/$tag-$arch.bytes") bytes"
    bash images/smoke-r.sh "$image" "$version" "$bioc" "$arch" "$os"
    if [[ ( $bioc == 3.18 || $bioc == 3.24 ) && $arch == amd64 ]]; then
      docker run --rm -i -w /tmp/check "$image" Rscript - < images/cytometry.R \
        | tee "images/out/$tag-$arch.log"
      grep '^RESULT,' "images/out/$tag-$arch.log" > "images/out/$tag-$arch.result"
    fi
  else
    [[ $general_layers == "$layers" ]]
    docker run --rm --network none "$image" sh -ec '
      test "$RENVVV_PROVIDER_PROFILE" = satvi
      test "$RENVVV_PROVIDER_SATVI_URLS" = https://satvilab.r-universe.dev'
  fi
done
