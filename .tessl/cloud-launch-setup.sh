#!/usr/bin/env bash
# Prepares a Tessl cloud machine to work on this repository: installs what
# ci/scripts/render-profile.sh and extensions/*/build.sh need beyond the
# machine's own tools, plus shellcheck for the shell scripts. Then sets up
# commit signing from the factory environment's GIT_SIGNING_KEY secret, so
# factory runs can follow the rule that every commit is signed.
#
# Runs from the clone root before every cloud run, without root: the machine
# has no sudo. Anything installed goes in ~/.local/bin, because PATH changes
# made here don't reach the agent.
set -eo pipefail

bin="$HOME/.local/bin"
mkdir -p "$bin"
# Lets the checks below find what lands in $bin; the agent gets it some other way.
export PATH="$bin:$PATH"

# crane exports the Talos extensions catalog in render-profile.sh.
if command -v crane >/dev/null 2>&1; then
  echo "crane already installed: $(crane version)"
else
  echo "Installing crane into $bin"
  GOBIN="$bin" go install github.com/google/go-containerregistry/cmd/crane@latest
  "$bin/crane" version
fi

# gh downloads plugin releases in build.sh and comes with the machine.
# The machine has no sudo, so shellcheck, which checks the scripts, comes from
# the shellcheck-py wheel (it ships the shellcheck binary) rather than apt.
if command -v shellcheck >/dev/null 2>&1; then
  echo "shellcheck already installed"
else
  echo "Installing shellcheck into $bin"
  UV_TOOL_BIN_DIR="$bin" uv tool install shellcheck-py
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

# The signing key can be an SSH private key or an armored PGP private key,
# given as-is, with literal \n escapes, with CRLF line endings, with its
# newlines flattened to spaces, or base64-encoded. Flattened PGP armor loses
# its header lines (Version:, Comment:), which GnuPG doesn't need; they are
# found only when each newline became one space, so the blank line after them
# shows as two.
#
# GitHub marks a commit verified only when the committer's email belongs to
# the account that holds the key. Set GIT_SIGNING_NAME and GIT_SIGNING_EMAIL
# in the environment to commit as that account.
#
# The key is never printed.
setup_commit_signing() {
  echo "Decoding GIT_SIGNING_KEY"
  local key="$GIT_SIGNING_KEY"
  if [[ "$key" != *"-----BEGIN"* ]]; then
    key="$(printf '%s' "$key" | base64 -d 2>/dev/null || true)"
  fi
  key="${key//$'\r'/}"
  # A trailing newline from an editor or echo isn't part of the key.
  while [[ "$key" == *$'\n' ]]; do
    key="${key%$'\n'}"
  done
  if [[ "$key" != *$'\n'* ]]; then
    key="$(printf '%b' "$key")"
  fi
  # Secret stores often flatten newlines to spaces; rebuild the lines.
  if [[ "$key" != *$'\n'* && "$key" =~ ^\ *(-----BEGIN\ [A-Z\ ]+-----)(.*)(-----END\ [A-Z\ ]+-----)\ *$ ]]; then
    local begin="${BASH_REMATCH[1]}" body="${BASH_REMATCH[2]}" end="${BASH_REMATCH[3]}"
    if [[ "$begin" == *PGP* ]]; then
      # Drop the armor headers, which end at the first blank line.
      if [[ "$body" == ?*"  "* ]]; then
        body="${body#*"  "}"
      fi
      begin+=$'\n'
    fi
    body="${body#"${body%%[! ]*}"}"
    body="${body%"${body##*[! ]}"}"
    key="$begin"$'\n'"${body// /$'\n'}"$'\n'"$end"
  fi
  local key_lines
  key_lines="$(printf '%s\n' "$key" | wc -l | tr -d ' ')"

  case "$key" in
    *"-----BEGIN OPENSSH PRIVATE KEY-----"*)
      echo "Configuring SSH commit signing"
      install -d -m 700 "$HOME/.ssh"
      local key_file="$HOME/.ssh/git_signing_key"
      (umask 077 && printf '%s\n' "$key" > "$key_file")
      if ! ssh-keygen -y -f "$key_file" > "$key_file.pub"; then
        echo "Could not load GIT_SIGNING_KEY ($key_lines lines after decoding)" >&2
        exit 1
      fi
      git config --global gpg.format ssh
      git config --global user.signingkey "$key_file"
      ;;
    *"-----BEGIN PGP PRIVATE KEY BLOCK-----"*)
      echo "Configuring PGP commit signing"
      # Take the fingerprint from this key, not the keyring, which can still
      # hold a key from an earlier run.
      local fingerprint
      fingerprint="$(printf '%s\n' "$key" | gpg --batch --with-colons --import-options show-only --import 2>/dev/null | awk -F: '$1 == "fpr" { print $10; exit }')"
      if [[ -z "$fingerprint" ]]; then
        echo "Could not read GIT_SIGNING_KEY ($key_lines lines after decoding)" >&2
        exit 1
      fi
      printf '%s\n' "$key" | gpg --batch --import 2>/dev/null
      git config --global gpg.format openpgp
      git config --global user.signingkey "$fingerprint"
      ;;
    *)
      echo "GIT_SIGNING_KEY is neither an OpenSSH nor a PGP private key ($key_lines lines after decoding)" >&2
      exit 1
      ;;
  esac

  git config --global commit.gpgsign true
  git config --global tag.gpgsign true

  if [[ -n "${GIT_SIGNING_NAME:-}" ]]; then
    echo "Setting committer name"
    git config --global user.name "$GIT_SIGNING_NAME"
  fi
  if [[ -n "${GIT_SIGNING_EMAIL:-}" ]]; then
    echo "Setting committer email"
    git config --global user.email "$GIT_SIGNING_EMAIL"
  fi

  echo "Checking that git can sign"
  local check_dir
  check_dir="$(mktemp -d)"
  git -C "$check_dir" init -q
  git -C "$check_dir" -c user.name=check -c user.email=check@example.invalid \
    commit -q --allow-empty -m "signing check"
  rm -rf "$check_dir"
  echo "Commit signing is ready"
}

if [[ -z "${GIT_SIGNING_KEY:-}" ]]; then
  echo "GIT_SIGNING_KEY is not set; skipping commit signing setup"
else
  setup_commit_signing
fi
