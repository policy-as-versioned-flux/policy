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
done

echo "== every policy in this release carries the same version =="
# "Policy version -- a semantic version of the WHOLE policy body" (CONTEXT.md):
# a release can't tag itself 2.1.1 while one policy dir is still at 2.0.0.
first="${versions[0]}"
for v in "${versions[@]}"; do
  [ "$v" = "$first" ] || { echo "FAIL: mixed versions in one release: $first vs $v"; exit 1; }
done
echo "OK: all policies at $first"
