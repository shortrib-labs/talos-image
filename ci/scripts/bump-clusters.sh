#!/bin/sh
# Points every Talos cluster in lab.shortrib.net-clusters at a worker image,
# and commits the change if there is one.
#
#   bump-clusters.sh <clusters-repo> <image-name> <bump-dir>
#
# Each cluster's clusters/capybara/hosted-clusters/<cluster>/values.yaml
# carries one TALOS_WORKER_IMAGE line; only its value changes. Writes into
# <bump-dir>, for the steps that push and open the PR:
#   changed   yes or no
#   branches  a JSON list of branches to push: ["$BRANCH"], or [] when
#             nothing changed, so the pipeline's across step pushes nothing
#   clusters  the clusters bumped, one per line
#   title     the commit and PR title
# Needs BRANCH in the environment.
set -eu

repo=$1
image=$2
out=$3

: "${BRANCH:?BRANCH is required}"
case "$BRANCH" in
  *[!a-z0-9/._-]*|'') echo "unexpected branch name: ${BRANCH}" >&2; exit 1 ;;
esac
case "$image" in
  *[!a-z0-9.-]*|'') echo "unexpected image name: ${image}" >&2; exit 1 ;;
esac

: > "$out/clusters"
for values in "$repo"/clusters/capybara/hosted-clusters/*/values.yaml; do
  grep -q '^[[:space:]]*TALOS_WORKER_IMAGE:' "$values" || continue
  cluster=$(basename "$(dirname "$values")")
  sed -i "s|^\([[:space:]]*TALOS_WORKER_IMAGE:[[:space:]]*\)[^[:space:]#]*|\1${image}|" "$values"
  if ! git -C "$repo" diff --quiet -- "$values"; then
    echo "$cluster" >> "$out/clusters"
  fi
done

title="Moves the Talos workers to ${image}"
echo "$title" > "$out/title"

if [ ! -s "$out/clusters" ]; then
  echo "every cluster already boots its workers from ${image}"
  echo no > "$out/changed"
  echo '[]' > "$out/branches"
  exit 0
fi

echo yes > "$out/changed"
printf '["%s"]\n' "$BRANCH" > "$out/branches"
git -C "$repo" config user.name "talos-image pipeline"
git -C "$repo" config user.email "concourse@shortrib.dev"
git -C "$repo" commit -q -a -m "$title" -m "Bumped by Concourse (platform/talos-image) after the image landed in Prism."
git -C "$repo" show --stat HEAD
