#!/usr/bin/env bash
set -euo pipefail
version=${1:?Укажите версию для переноса}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
image=pipeline-lab
repo=localhost:8081
src="$repo/docker/helloworldprinted/$image:$version"
stage="$repo/docker-staging-local/$image:$version"
release="$repo/docker-release-local/$image:$version"
docker pull --platform linux/amd64 "$src"
docker tag "$src" "$stage"
docker push "$stage"
docker pull --platform linux/amd64 "$stage"
id=$(docker run --platform linux/amd64 -d -p 127.0.0.1::8000 "$stage")
trap 'docker rm -f "$id" >/dev/null' EXIT
addr=$(docker port "$id" 8000/tcp)
curl -fsS --retry 8 --retry-all-errors --retry-delay 1 "$addr/health" |
  jq -e '.status=="ok"'
curl -fsS "$addr/" | jq -e --arg v "$version" '.version==$v'
jf rt docker-promote "$image" docker-staging-local docker-release-local \
  --source-tag="$version" --copy=true
jf rt s "docker-release-local/$image/$version/*" --include="path"
docker pull --platform linux/amd64 "$release"
for ref in "$src" "$stage" "$release"; do
  docker image inspect "$ref" --format '{{.Id}}'
done
test "$(docker image inspect "$src" --format '{{.Id}}')" = \
     "$(docker image inspect "$release" --format '{{.Id}}')"
