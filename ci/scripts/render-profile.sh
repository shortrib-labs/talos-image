#!/bin/sh
# Renders an imager profile for one Talos version from a template, resolving
# each official extension to the digest that version's extensions catalog
# lists (ghcr.io/siderolabs/extensions:<version>, file image-digests).
#
#   render-profile.sh <template> <official-extensions> <version> <extension-tarball> <output>
#
# Needs crane, and anonymous pulls from ghcr.io.
set -eu

template=$1
extensions=$2
version=$3
tarball=$4
output=$5

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

crane export "ghcr.io/siderolabs/extensions:${version}" - | tar -x -C "$work" image-digests

refs="$work/refs"
: > "$refs"
grep -v -e '^#' -e '^[[:space:]]*$' "$extensions" | while read -r name; do
  # Entries look like ghcr.io/siderolabs/gvisor:20260706.0@sha256:...
  ref=$(grep -E "^ghcr\.io/${name}:[^@]+@sha256:[0-9a-f]{64}$" "$work/image-digests" || true)
  count=$(printf '%s\n' "$ref" | grep -c . || true)
  if [ "$count" -ne 1 ]; then
    echo "expected exactly one digest for ${name} in extensions:${version}, found ${count}" >&2
    exit 1
  fi
  printf '    - imageRef: %s\n' "$ref" >> "$refs"
done

awk -v version="$version" -v tarball="$tarball" -v refs="$refs" '
  /@OFFICIAL_EXTENSIONS@/ { while ((getline line < refs) > 0) print line; next }
  { gsub(/@TALOS_VERSION@/, version); gsub(/@EXTENSION_TARBALL@/, tarball); print }
' "$template" > "$output"

if grep -q '@[A-Z_]*@' "$output"; then
  echo "unfilled placeholder in ${output}" >&2
  exit 1
fi

cat "$output"
