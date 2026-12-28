#!/usr/bin/env bash
# Builds the harbor-credential-provider system extension as a flat tarball
# (manifest.yaml + rootfs/), the form the imager's `tarballPath` input reads.
# Nothing is pushed to a registry. Usage: build.sh <output.tar>
set -euo pipefail

version=v0.3.0
repo=container-registry/harbor-workload-identity-federation
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cd "$work"
gh release download "$version" -R "$repo" \
  -p harbor-credential-provider-linux-amd64 -p SHA256SUMS
grep 'harbor-credential-provider-linux-amd64$' SHA256SUMS | sha256sum -c

mkdir -p layer/rootfs/usr/local/lib/kubelet/credentialproviders
cp "$here/manifest.yaml" layer/manifest.yaml
install -m 0755 harbor-credential-provider-linux-amd64 \
  layer/rootfs/usr/local/lib/kubelet/credentialproviders/harbor-credential-provider

tar -C layer --owner=0 --group=0 --numeric-owner --sort=name \
  --mtime=@0 -cf "$out" .
