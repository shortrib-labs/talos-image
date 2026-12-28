#!/usr/bin/env bash
# Builds the harbor-credential-provider system extension as a flat tarball
# (manifest.yaml + rootfs/), the form the imager's `tarballPath` input reads.
# Nothing is pushed to a registry.
#
#   build.sh <output.tar> [release-dir]
#
# release-dir holds a plugin release as Concourse's github-release resource
# fetches it: harbor-credential-provider-linux-amd64, SHA256SUMS and a
# `version` file. Without it, the release named by VERSION (default v0.3.0)
# is downloaded with gh. Either way the binary is checked against SHA256SUMS.
set -euo pipefail

repo=container-registry/harbor-workload-identity-federation
binary=harbor-credential-provider-linux-amd64
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ -n "${2:-}" ]; then
  release=$(realpath "$2")
  version=v$(sed 's/^v//' "$release/version")
else
  version=${VERSION:-v0.3.0}
  release="$work/release"
  mkdir -p "$release"
  gh release download "$version" -R "$repo" -D "$release" -p "$binary" -p SHA256SUMS
fi

(cd "$release" && grep " ${binary}\$" SHA256SUMS | sha256sum -c -)

mkdir -p "$work/layer/rootfs/usr/local/lib/kubelet/credentialproviders"
sed "s/@VERSION@/${version}/" "$here/manifest.yaml" > "$work/layer/manifest.yaml"
install -m 0755 "$release/$binary" \
  "$work/layer/rootfs/usr/local/lib/kubelet/credentialproviders/harbor-credential-provider"

tar -C "$work/layer" --owner=0 --group=0 --numeric-owner --sort=name \
  --mtime=@0 -cf "$out" .
echo "built ${out} (harbor-credential-provider ${version})"
