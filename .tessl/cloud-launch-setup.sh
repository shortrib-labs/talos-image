#!/usr/bin/env bash
# Prepares a Tessl cloud machine to work on this repository: installs what
# ci/scripts/render-profile.sh and extensions/*/build.sh need beyond the
# machine's own tools, plus shellcheck for the shell scripts.
#
# Runs from the clone root before every cloud run. Anything installed goes in
# ~/.local/bin, because PATH changes made here don't reach the agent.
set -eo pipefail

bin="$HOME/.local/bin"
mkdir -p "$bin"

# crane exports the Talos extensions catalog in render-profile.sh.
if command -v crane >/dev/null 2>&1; then
  echo "crane already installed: $(crane version)"
else
  echo "Installing crane into $bin"
  GOBIN="$bin" go install github.com/google/go-containerregistry/cmd/crane@latest
  "$bin/crane" version
fi

# gh downloads plugin releases in build.sh; shellcheck checks the scripts.
missing=()
command -v gh >/dev/null 2>&1 || missing+=(gh)
command -v shellcheck >/dev/null 2>&1 || missing+=(shellcheck)
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Installing ${missing[*]} with apt"
  sudo apt-get update -qq
  sudo apt-get install -y -qq "${missing[@]}"
fi
echo "gh: $(gh --version | head -n1)"
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"

# build.sh needs GNU tar for reproducible tarballs (--sort=name, --mtime).
echo "Checking tar supports --sort"
if ! tar --version 2>/dev/null | grep -q 'GNU tar'; then
  echo "build.sh needs GNU tar (--sort=name, --mtime); found: $(tar --version 2>&1 | head -n1)" >&2
  exit 1
fi
echo "tar: $(tar --version | head -n1)"
