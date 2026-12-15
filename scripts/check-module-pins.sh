#!/usr/bin/env bash
# Policy: every module source under live/ must be a git source pinned to a
# release tag (module-<name>/vX.Y.Z). Relative paths and branch refs are
# rejected so no environment can silently track module HEAD.
set -euo pipefail

cd "$(dirname "$0")/.."

fail=0
while IFS= read -r line; do
  file="${line%%:*}"
  src="${line#*source*=}"
  src="${src//\"/}"
  src="$(echo "$src" | xargs)"

  # Provider sources inside required_providers look like "hashicorp/aws".
  if [[ "$src" =~ ^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+$ ]]; then
    continue
  fi

  if [[ "$src" =~ ^git::https://github\.com/sammorgandk/unruffled-puffin\.git//modules/[a-z0-9-]+\?ref=module-[a-z0-9-]+/v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    continue
  fi
  echo "UNPINNED MODULE SOURCE in $file: $src" >&2
  fail=1
done < <(grep -rn --include='*.tf' -E '^\s*source\s*=' live/)

if [[ $fail -eq 0 ]]; then
  echo "ok: all live/ module sources are pinned to release tags"
fi
exit $fail
