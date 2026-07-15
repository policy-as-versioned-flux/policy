#!/usr/bin/env bash
# Issue 25: policy handbook, generated fresh from any signed tag -- every
# field below is read straight out of that tag's tree, nothing here is
# hand-maintained, so the handbook can never drift from what's enforced.
#
# Issue 26 (--with-summaries): weaves in agent-authored plain-language
# summaries via a real `claude -p` call per policy, cached by a hash of the
# rationale content that produced them -- see verify-fresh.sh for the check
# that a rationale change invalidates its cached summary.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TAG="${1:?usage: generate.sh <tag> [--with-summaries]}"
WITH_SUMMARIES=false
[ "${2:-}" = "--with-summaries" ] && WITH_SUMMARIES=true

git rev-parse "refs/tags/$TAG" >/dev/null 2>&1 || { echo "no such tag: $TAG" >&2; exit 1; }

show() { git show "$TAG:$1" 2>/dev/null || true; }

summarize() {
  local name="$1" rationale="$2" hash cache_file
  hash=$(printf '%s' "$rationale" | shasum -a 256 | cut -c1-12)
  cache_file="handbook/.cache/$name-$hash.md"
  if [ ! -f "$cache_file" ]; then
    mkdir -p handbook/.cache
    claude -p "Write a 2-3 sentence plain-language summary of the policy below, for a
non-technical reader (a business stakeholder, not an engineer). No jargon,
no policy/field names, just what it requires and why it matters to the
business. Rationale:

$rationale" --output-format text > "$cache_file.tmp"
    mv "$cache_file.tmp" "$cache_file"
  fi
  cat "$cache_file"
}

echo "# Policy handbook -- \`$TAG\`"
echo
echo "Generated from \`$TAG\` (\`./handbook/generate.sh $TAG\`) -- every field below is read"
echo "straight out of that tag's tree. Regenerating from a different tag reflects that"
echo "version's own policy set; nothing here is hand-maintained."
echo

for policy_path in $(git ls-tree -r --name-only "$TAG" -- workloads/kyverno cloud 2>/dev/null | grep '/policy\.yaml$' | sort); do
  dir=$(dirname "$policy_path")
  name=$(basename "$dir")
  plane=workload
  [[ "$dir" == cloud/* ]] && plane=cloud

  policy_yaml=$(show "$policy_path")
  action=$(yq '.spec.validationActions[0]' <<<"$policy_yaml")
  version=$(show "$dir/kustomization.yaml" | yq '.labels[0].pairs["mycompany.com/policy-version"]')
  created=$(yq '.metadata.annotations["mycompany.com/created"] // "-"' <<<"$policy_yaml")
  reviewed=$(yq '.metadata.annotations["mycompany.com/last-reviewed"] // "-"' <<<"$policy_yaml")
  rationale=$(show "rationale/$name/rationale.md")

  echo "## $name ($plane plane)"
  echo
  echo "- **Version:** $version"
  echo "- **Enforcement:** $action"
  echo "- **Created:** $created  **Last reviewed:** $reviewed"
  echo
  if $WITH_SUMMARIES; then
    echo "**In plain terms:**"
    echo
    summarize "$name" "$rationale"
    echo
  fi
  echo "<details><summary>Full rationale</summary>"
  echo
  echo "$rationale"
  echo
  echo "</details>"
  echo
done
