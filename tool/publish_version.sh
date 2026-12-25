#!/usr/bin/env bash
# Records a finished release in git: writes the version into pubspec.yaml,
# commits it, and pushes the commit to main together with the release tag.
#
#   tool/publish_version.sh <name> <build>
#
# Run it in a checkout of the commit the release was built from. The tag points
# at that commit plus the version bump. If main has moved on meanwhile, main
# gets its own bump commit on top. Pushes made with GITHUB_TOKEN start no
# workflow, and "[skip ci]" keeps that true for any other token.
set -euo pipefail

name=$1
build=$2
tag="v$name"

if git ls-remote --exit-code --tags origin "refs/tags/$tag" > /dev/null; then
  echo "$tag is already published"
  exit 0
fi

bump() {
  sed -i.bak -E "s/^version:.*/version: $name+$build/" pubspec.yaml
  rm pubspec.yaml.bak
  git commit --quiet -m "Release $tag [skip ci]" -- pubspec.yaml
}

built_from=$(git rev-parse HEAD)
git checkout --quiet --detach
bump
git tag "$tag"

for attempt in 1 2 3; do
  git fetch --quiet origin main
  if [[ $(git rev-parse origin/main) != "$built_from" ]]; then
    git checkout --quiet --detach origin/main
    bump
  fi
  # --atomic: never a tag without the bump on main, or the other way round.
  if git push --atomic origin "HEAD:refs/heads/main" "refs/tags/$tag"; then
    exit 0
  fi
  echo "Push $attempt was rejected, trying again on the newest main"
  sleep 5
done
echo "error: could not push $tag" >&2
exit 1
