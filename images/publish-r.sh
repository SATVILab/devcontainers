#!/usr/bin/env bash
set -euo pipefail

registry=ghcr.io/satvilab/devcontainers-main
: "${GH_TOKEN:?Requires GHCR publishing access}"
printf '%s\n' "$GH_TOKEN" | docker login ghcr.io --username "$GITHUB_ACTOR" --password-stdin
trap 'docker logout ghcr.io' EXIT
printf 'provider,r,bioconductor,image,digest,architectures\n' > r-images.csv

for entry in $(jq -c '.[]' images/r-versions.json); do
  version=$(jq -r .r <<< "$entry")
  bioc=$(jq -r .bioc <<< "$entry")
  for release in "" "$bioc"; do
    tag="r-$version${release:+-bioc-$release}"
    sources=()
    architectures=()
    for platform in $(jq -r '.platforms[]' <<< "$entry"); do
      arch=${platform#linux/}
      archive="images/out/$tag-$arch.tar.gz"
      test -f "$archive"
      local_tag="satvi-r:$tag-$arch"
      target="$registry:$tag-$arch"
      docker load -i "$archive"
      rm "$archive"
      docker tag "$local_tag" "$target"
      docker push "$target"
      docker image rm "$local_tag" "$target"
      sources+=("$target")
      architectures+=("$arch")
    done
    (( ${#sources[@]} > 0 ))
    docker buildx imagetools create -t "$registry:$tag" "${sources[@]}"
    digest=$(docker buildx imagetools inspect "$registry:$tag" --format '{{json .Manifest}}' | jq -er .digest)
    provider=satvilab
    if [[ -n "$release" ]]; then provider=satvilab-bioc; fi
    arches=$(IFS=';'; echo "${architectures[*]}")
    printf '%s,%s,%s,%s,%s,%s\n' "$provider" "$version" "$release" "$registry:$tag" "$digest" "$arches" >> r-images.csv
  done
done
