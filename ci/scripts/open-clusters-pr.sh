#!/bin/sh
# Opens, or refreshes, the clusters repo's PR for a worker image bump.
#
#   open-clusters-pr.sh <bump-dir> <image-dir>
#
# <bump-dir> is bump-clusters.sh's output; <image-dir> is a get of the
# talos-worker-image resource. The bump is already pushed to $BRANCH. Needs
# GH_TOKEN, REPO and BRANCH in the environment.
set -eu

bump=$1
image=$2

if [ "$(cat "$bump/changed")" != yes ]; then
  echo "nothing to bump; no PR"
  exit 0
fi

name=$(cat "$image/name")
body=$(mktemp)
trap 'rm -f "$body"' EXIT
{
  echo "A new Talos worker image is in Prism, built by the talos-image pipeline:"
  echo
  echo "- **Image:** \`${name}\`"
  echo "- **Prism UUID:** \`$(cat "$image/uuid")\`"
  echo "- **Content hash:** \`$(cat "$image/content")\`"
  echo "- **Description:** $(cat "$image/description" | sed 's/ content: [^ ]*$//')"
  echo
  echo "This sets \`TALOS_WORKER_IMAGE\` for:"
  echo
  sed 's/^/- /' "$bump/clusters"
  echo
  echo "Each worker template is named after its image, so merging creates new"
  echo "templates. A cluster on straight rolls (gerbil) then replaces its workers"
  echo "right away; one on OnDelete (opossum) moves each worker when it is deleted."
  echo "Merging is the rollout: check the image boots before you merge."
  echo
  echo "Opened by Concourse (\`platform/talos-image\`, job \`update-clusters\`). A newer image"
  echo "rewrites this PR rather than opening another."
} > "$body"

existing=$(gh pr list --repo "$REPO" --head "$BRANCH" --state open --json number --jq '.[0].number // empty')
if [ -n "$existing" ]; then
  gh pr edit "$existing" --repo "$REPO" --title "$(cat "$bump/title")" --body-file "$body"
  echo "updated PR #${existing}"
else
  gh pr create --repo "$REPO" --base main --head "$BRANCH" --title "$(cat "$bump/title")" --body-file "$body"
fi
