#!/usr/bin/env bash
set -euo pipefail

version=$(jq -er .r <<< "$ENTRY")
base=$(jq -er .base <<< "$ENTRY")
bioc=$(jq -er .bioc <<< "$ENTRY")
mkdir -p images/out
platform=$(jq -er .platform <<< "$ENTRY")
arch=${platform#linux/}
for variant in plain bioc; do
  suffix=
  release=
  if [[ "$variant" == bioc ]]; then
    suffix="-bioc-$bioc"
    release=$bioc
  fi
  tag="r-$version$suffix-$arch"
  docker buildx build --platform "$platform" --load -t "satvi-r:$tag" \
    --build-arg "BASE_IMAGE=$base" --build-arg "BIOCONDUCTOR=$release" images
  bash images/smoke-r.sh "satvi-r:$tag" "$version" "$release"
  if [[ "${PUBLISH:-false}" == true ]]; then
    docker save "satvi-r:$tag" | gzip -1 > "images/out/$tag.tar.gz"
  fi
  docker image rm "satvi-r:$tag"
done
