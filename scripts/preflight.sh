#!/usr/bin/env bash
set -Eeuo pipefail

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

command -v bash >/dev/null || fail "bash is required"
command -v git >/dev/null || fail "git is required"
command -v shellcheck >/dev/null || fail "shellcheck is required in CI"

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

while IFS= read -r -d '' script; do
  bash -n "$script" || fail "Shell syntax check failed: $script"
done < <(find scripts -type f -name '*.sh' -print0)

shellcheck scripts/*.sh
printf 'Smart UI OS build preflight passed.\n'
