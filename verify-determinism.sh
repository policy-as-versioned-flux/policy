#!/usr/bin/env bash
# Issue 22 / ADR-0006: proves no policy body (spec.validations,
# spec.matchConditions -- the CEL the engine actually evaluates) references
# advisory metadata or time-conditional logic. See ADVISORY-METADATA.md's
# "Why this is safe" section: Kyverno's CEL context for these fields is
# `object`/`oldObject`/`request`/`authorizer` only -- there is no variable
# exposing the ValidatingPolicy's own metadata to its own body, so this
# can't actually happen even if someone tried. This is a static,
# defence-in-depth check on top of that structural guarantee, not a
# substitute for it -- it exists to catch the *appearance* of drift early
# (a suspiciously-named CEL variable, a copy-pasted comment) at review time,
# not to detect a bypass that couldn't compile in the first place.
set -euo pipefail
cd "$(dirname "$0")"

fail=0
for f in workloads/kyverno/*/policy.yaml cloud/*/policy.yaml; do
  # Only the engine-evaluated CEL, not the whole file (annotations
  # legitimately mention "rationale.md" by path -- that's for humans/agents,
  # ADR-0007 -- so scope this to spec.validations/spec.matchConditions only).
  body=$(yq '.spec.validations, .spec.matchConditions' "$f")
  for term in created lastReviewed last-reviewed risk ethos rationale now\( timestamp\(; do
    if grep -qi "$term" <<<"$body"; then
      echo "FAIL: $f references '$term' inside spec.validations/matchConditions"
      fail=1
    fi
  done
done

[ "$fail" -eq 0 ] && echo "OK: no policy body references advisory metadata or time-conditional logic" || exit 1
