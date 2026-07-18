#!/usr/bin/env bash
# Runnable check for the policy repo scaffold (issues 02, 03, 08):
#   1. kyverno test fixtures pass/fail/skip as expected (the CEL logic + version
#      self-scoping), for every policy currently in the tree.
#   2. kustomize renders the nameSuffix + cosmetic version label from the one
#      substituted value in kustomization.yaml, and the matchConditions
#      version-scope expression (hand-synced, not kustomize-substituted --
#      see the ponytail comment in each policy.yaml for why) agrees with it.
#
# What this does NOT prove: `kyverno test` evaluates the CEL rule, not the
# admission-webhook behaviour that validationActions actually controls (Audit
# reports-but-admits vs Deny refuses). See ./verify-live.sh for that, run
# against a live cluster (fleet/up.sh).
set -euo pipefail
cd "$(dirname "$0")"

versions=()
for dir in workloads/kyverno/*/ cloud/*/; do
  name=$(basename "$dir")
  base=$(dirname "$dir")
  echo "== kyverno test: $name =="
  kyverno test "tests/$name"

  echo "== kustomize build: nameSuffix + cosmetic label + matchConditions agree ($name) =="
  out=$(kustomize build "$base/$name")
  got_name=$(yq '.metadata.name' <<<"$out")
  label=$(yq '.metadata.labels."mycompany.com/policy-version"' <<<"$out")
  match_expr=$(yq '.spec.matchConditions[0].expression' <<<"$out")
  [ "$got_name" = "$name-$label" ] || { echo "FAIL: nameSuffix ('$got_name') and label ('$label') disagree on the version"; exit 1; }
  grep -q "== '$label'" <<<"$match_expr" || { echo "FAIL: matchConditions expression doesn't reference '$label' -- hand-sync drifted:"; echo "$match_expr"; exit 1; }
  echo "OK: name=$got_name, policy-version label=$label, matchConditions agrees"
  versions+=("$label")

  # wave-4 audit (2026-07-18): the description annotation's rationale.md cross-reference had a
  # broken relative path in 3 of 5 policies (workloads/kyverno/* is one directory deeper than
  # cloud/*, and the copy-pasted "../../" only ever worked for the shallower one) -- undetected by
  # 9+ prior audit waves because nothing actually resolved the path. Resolve it for real now.
  desc=$(yq '.metadata.annotations."policies.kyverno.io/description"' "$dir/policy.yaml")
  rel=$(grep -oE '\.\./[a-zA-Z0-9./_-]*rationale\.md' <<<"$desc" || true)
  [ -n "$rel" ] || { echo "FAIL: $name's description annotation has no rationale.md cross-reference"; exit 1; }
  target=$(cd "$dir" && realpath -q "$rel" 2>/dev/null || true)
  [ -n "$target" ] && [ -f "$target" ] || { echo "FAIL: $name's rationale.md cross-reference ('$rel') doesn't resolve to a real file"; exit 1; }
  echo "OK: rationale.md cross-reference resolves ($rel)"
done

echo "== every policy in this release carries the same version =="
# "Policy version -- a semantic version of the WHOLE policy body" (CONTEXT.md):
# a release can't tag itself 2.1.1 while one policy dir is still at 2.0.0.
first="${versions[0]}"
for v in "${versions[@]}"; do
  [ "$v" = "$first" ] || { echo "FAIL: mixed versions in one release: $first vs $v"; exit 1; }
done
echo "OK: all policies at $first"
