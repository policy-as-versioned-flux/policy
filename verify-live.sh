#!/usr/bin/env bash
# Runnable check for issue 03's last claim: the Audit lane-keeper reports but
# admits, the Deny gate refuses -- a distinction `kyverno test` can't show,
# since it evaluates the CEL rule, not the admission webhook. Requires a live
# cluster with Kyverno (fleet/up.sh); applies+removes the policies directly
# with kubectl, bypassing GitOps (Flux wiring lands in a later issue).
#
# Loops over every policy currently in the tree and checks it by its own
# validationActions, rather than assuming which named policy plays which
# role: require-department-label was Audit at launch and is Deny from
# v2.0.0 (issue 07's Audit -> Deny promotion), so a script that hardcoded
# "require-department-label = the Audit example" broke the moment that
# promotion shipped (found running this against v2.1.1's content).
set -euo pipefail
cd "$(dirname "$0")"

cleanup() {
  kubectl delete pod -l verify-live=policy-as-versioned-flux --ignore-not-found >/dev/null
}
trap cleanup EXIT

for dir in workloads/kyverno/*/; do
  name=$(basename "$dir")
  echo "== apply $name =="
  policy=$(kubectl apply -k "$dir" -o name)
  # ValidatingPolicy has no `Ready`-typed condition (unlike FluxInstance/HelmRelease
  # elsewhere in this repo) -- .status.conditionStatus.ready is the field Kyverno
  # actually exposes, still via native `kubectl wait`, not a hand-rolled poll loop.
  kubectl wait --for=jsonpath='{.status.conditionStatus.ready}'=true "$policy" --timeout=60s >/dev/null

  out=$(kustomize build "$dir")
  full_name=$(yq '.metadata.name' <<<"$out")
  action=$(yq '.spec.validationActions[0]' <<<"$out")
  version=$(yq '.metadata.labels."mycompany.com/policy-version"' <<<"$out")

  fail_fixture=$(yq '.metadata.name = "live-fail-'"$name"'" | .metadata.labels += {"verify-live": "policy-as-versioned-flux"}' "tests/$name/pod-fail.yaml")

  if [ "$action" = "Deny" ]; then
    echo "== $name (Deny gate, v$version): its own failing fixture is refused =="
    if kubectl apply -f - >/dev/null 2>&1 <<<"$fail_fixture"; then
      echo "FAIL: $full_name (Deny) admitted its own failing fixture"; exit 1
    fi
    echo "OK: refused"
  else
    echo "== $name (Audit lane-keeper, v$version): its own failing fixture admits but is reported =="
    kubectl apply -f - >/dev/null <<<"$fail_fixture"
    kubectl get "pod/live-fail-$name" >/dev/null || { echo "FAIL: $full_name (Audit) blocked admission"; exit 1; }
    reported=false
    # PolicyReport write-back is async (background scan, not synchronous with
    # the API response, can take tens of seconds) -- poll for it, not a
    # substitute for kubectl wait, there's no condition to wait on, only a
    # report that doesn't exist yet.
    for _ in $(seq 1 60); do
      fails=$(kubectl get polr -A -o json | jq --arg policy "$full_name" --arg pod "live-fail-$name" \
        '[.items[] | select(.scope.name==$pod) | .results[]? | select(.policy==$policy and .result=="fail")] | length')
      [ "$fails" -ge 1 ] && { reported=true; break; }
      sleep 1
    done
    $reported || { echo "FAIL: no PolicyReport fail entry for live-fail-$name"; exit 1; }
    echo "OK: admitted and reported"
    kubectl delete "pod/live-fail-$name" --ignore-not-found >/dev/null
  fi
  kubectl delete -k "$dir" --ignore-not-found >/dev/null
done
