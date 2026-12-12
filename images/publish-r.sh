#!/usr/bin/env bash
set -euo pipefail

registry=ghcr.io/satvilab/devcontainers-main
: "${GH_TOKEN:?Requires GHCR publishing access}"
printf '%s\n' "$GH_TOKEN" | docker login ghcr.io --username "$GITHUB_ACTOR" --password-stdin
trap 'docker logout ghcr.io' EXIT
# All bases are pinned. Replay only metadata after every native runner passed.
# A docker-container builder can re-use registry blobs without unpacking images.
docker buildx create --use --driver docker-container
printf 'provider,r,bioconductor,image,digest,architectures,os,profile,base,extra_layer_bytes\n' > r-images.csv
printf 'tag,arch,bytes,cytometry\n' > r-tests.csv

for entry in $(jq -c '.[]' images/r-versions.json); do
  version=$(jq -r .r <<< "$entry")
  bioc=$(jq -r .bioc <<< "$entry")
  os=$(jq -r .os <<< "$entry")
  base=$(jq -r .base <<< "$entry")
  tag="r-$version${bioc:+-bioc-$bioc}"
  provider=satvilab
  if [[ -n $bioc ]]; then provider=satvilab-bioc; fi
  for variant in general satvi; do
    suffix=
    if [[ $variant == satvi ]]; then suffix=-satvi; fi
    image="$registry:$tag$suffix"
    sources=()
    architectures=()
    for platform in $(jq -r '.platforms[]' <<< "$entry"); do
      arch=${platform#linux/}
      bytes=$(<"images/out/$tag-$arch.bytes")
      result=untested
      if [[ ( $bioc == 3.18 || $bioc == 3.24 ) && $arch == amd64 ]]; then
        result=$(paste -sd "|" "images/out/$tag-$arch.result")
        [[ $result == RESULT,* ]]
        result=${result//RESULT,/}
      fi
      if [[ $variant == general ]]; then
        printf '%s,%s,%s,%s\n' "$tag" "$arch" "$bytes" "$result" >> r-tests.csv
      fi
      target="$image-$arch"
      docker buildx build --platform "$platform" --push -t "$target" \
        --target "$variant" --build-arg "BASE_IMAGE=$base" images
      sources+=("$target")
      architectures+=("$arch")
    done
    (( ${#sources[@]} > 0 ))
    docker buildx imagetools create -t "$image" "${sources[@]}"
    digest=$(docker buildx imagetools inspect "$image" --format '{{json .Manifest}}' | jq -er .digest)
    arches=$(IFS=';'; echo "${architectures[*]}")
    printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,0\n' "$provider" "$version" "$bioc" "$image" \
      "$digest" "$arches" "$os" "$variant" "$base" >> r-images.csv
  done
done
