#!/usr/bin/env bash
# Runnable check for the policy repo scaffold (issues 02, 03):
#   1. kyverno test fixtures pass/fail/skip as expected (the CEL logic + version
#      self-scoping), for both the Audit lane-keeper and the Deny gate.
#   2. kustomize renders the nameSuffix and the objectSelector's policy-version
#      value from the one substituted value in kustomization.yaml, for both.
#
# What this does NOT prove: `kyverno test` evaluates the CEL rule, not the
# admission-webhook behaviour that validationActions actually controls (Audit
# reports-but-admits vs Deny refuses). See ./verify-live.sh for that, run
# against a live cluster (fleet/up.sh).
set -euo pipefail
cd "$(dirname "$0")"

versions=()
for dir in workloads/kyverno/*/; do
  name=$(basename "$dir")
  echo "== kyverno test: $name =="
  kyverno test "tests/$name"

  echo "== kustomize build: nameSuffix + selector substitution ($name) =="
  out=$(kustomize build "workloads/kyverno/$name")
  got_name=$(yq '.metadata.name' <<<"$out")
  selector=$(yq '.spec.matchConstraints.objectSelector.matchLabels."mycompany.com/policy-version"' <<<"$out")
  [ "$got_name" = "$name-$selector" ] || { echo "FAIL: nameSuffix ('$got_name') and selector ('$selector') disagree on the version"; exit 1; }
  echo "OK: name=$got_name, policy-version selector=$selector"
  versions+=("$selector")
done

echo "== every policy in this release carries the same version =="
# "Policy version -- a semantic version of the WHOLE policy body" (CONTEXT.md):
# a release can't tag itself 2.1.1 while one policy dir is still at 2.0.0.
first="${versions[0]}"
for v in "${versions[@]}"; do
  [ "$v" = "$first" ] || { echo "FAIL: mixed versions in one release: $first vs $v"; exit 1; }
done
echo "OK: all policies at $first"
