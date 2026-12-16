#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
version=${1:?Укажите номер релиза без префикса v}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
tag="v$version"
sha=$(git rev-parse HEAD)
test -z "$(git status --porcelain --untracked-files=no)"
if ! git rev-parse --verify --quiet "refs/tags/$tag" >/dev/null; then
  git tag "$tag"
fi
test "$(git rev-parse "$tag^{commit}")" = "$sha"
git push origin "refs/tags/$tag"
for i in {1..40}; do
  id=$(gh run list --workflow ci.yml --commit "$sha" --event push \
    --json databaseId,headBranch \
    --jq ".[] | select(.headBranch == \"$tag\") | .databaseId" | head -1)
  if [[ -n "$id" ]]; then break; fi
  sleep 4
done
test -n "$id"
gh run watch "$id" --exit-status --interval 8
./promote.sh "$version"
./deploy.sh "$version"
