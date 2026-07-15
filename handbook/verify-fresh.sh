#!/usr/bin/env bash
# Issue 26's "stale summaries cannot ship" claim, checked: a cached summary
# is keyed by a hash of the exact rationale.md content that produced it
# (see generate.sh's summarize()). If a policy's rationale.md has changed
# since its summary was cached, no cache file matches the new hash -- this
# fails loudly instead of shipping a summary that no longer describes the
# policy. Run before publishing the handbook, same as any other CI gate.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TAG="${1:?usage: verify-fresh.sh <tag>}"
git rev-parse "refs/tags/$TAG" >/dev/null 2>&1 || { echo "no such tag: $TAG" >&2; exit 1; }

stale=0
for policy_path in $(git ls-tree -r --name-only "$TAG" -- workloads/kyverno cloud 2>/dev/null | grep '/policy\.yaml$' | sort); do
  name=$(basename "$(dirname "$policy_path")")
  rationale=$(git show "$TAG:rationale/$name/rationale.md" 2>/dev/null || true)
  hash=$(printf '%s' "$rationale" | shasum -a 256 | cut -c1-12)
  cache_file="handbook/.cache/$name-$hash.md"
  if [ -f "$cache_file" ]; then
    echo "OK    $name -- cached summary matches current rationale.md"
  else
    echo "STALE $name -- no cached summary for the current rationale.md (hash $hash); run generate.sh --with-summaries first"
    stale=1
  fi
done

exit "$stale"
