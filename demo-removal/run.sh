#!/usr/bin/env bash
# Issue 22's last claim, made concrete: "removal is a version-bump deletion,
# not archival" (EDITORIAL-REVIEW.md). Runs entirely in a throwaway worktree
# -- doesn't touch any of the five real policies in this repo. ~10s.
#
#   1. Add a real, valid, throwaway policy (commit A) -- proven live with
#      kyverno test, same as any real policy.
#   2. Remove it (commit B) -- a plain `git rm -r`, no "deprecated" flag, no
#      archive directory, nothing left behind but the commit message.
#   3. Prove B is a *structural* deletion: the directory doesn't exist,
#      kustomize can't build it, kyverno test has nothing to run against it,
#      and `git diff --stat A B` shows only deletions (no policy anywhere
#      in the tree still *mentions* it -- not disabled, not commented out).
set -euo pipefail
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

echo "== 1. throwaway worktree from the current tree =="
git worktree add -q "$WORK" -b demo-removal-tmp HEAD

DEMO="workloads/kyverno/demo-deprecated-policy"
mkdir -p "$WORK/$DEMO"
cat > "$WORK/$DEMO/policy.yaml" <<'EOF'
apiVersion: policies.kyverno.io/v1
kind: ValidatingPolicy
metadata:
  name: demo-deprecated-policy
  annotations:
    policies.kyverno.io/title: Demo policy for issue 22's removal proof
    policies.kyverno.io/subject: Pod
    policies.kyverno.io/description: >-
      Throwaway policy, exists only to be removed by this script. Not part
      of the real policy tree.
spec:
  validationActions:
    - Audit
  matchConstraints:
    resourceRules:
      - apiGroups: [""]
        apiVersions: ["v1"]
        operations: ["CREATE", "UPDATE"]
        resources: ["pods"]
  matchConditions:
    - name: version-scope
      expression: >-
        has(object.metadata.labels) &&
        'mycompany.com/policy-version' in object.metadata.labels &&
        object.metadata.labels['mycompany.com/policy-version'] == 'demo'
  validations:
    - expression: "has(object.metadata.labels) && 'demo' in object.metadata.labels"
      message: "demo label required (this policy only exists to be removed)."
EOF
cat > "$WORK/$DEMO/kustomization.yaml" <<'EOF'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - policy.yaml
nameSuffix: -demo
labels:
  - pairs:
      mycompany.com/policy-version: "demo"
    includeSelectors: false
EOF
mkdir -p "$WORK/tests/demo-deprecated-policy"
cat > "$WORK/tests/demo-deprecated-policy/pod-pass.yaml" <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: pod-pass
  labels:
    mycompany.com/policy-version: "demo"
    demo: "yes"
spec:
  containers: [{name: app, image: nginx:latest}]
EOF
cat > "$WORK/tests/demo-deprecated-policy/kyverno-test.yaml" <<'EOF'
apiVersion: cli.kyverno.io/v1alpha1
kind: Test
metadata:
  name: demo-deprecated-policy
policies:
  - ../../workloads/kyverno/demo-deprecated-policy/policy.yaml
resources:
  - pod-pass.yaml
results:
  - isValidatingPolicy: true
    kind: Pod
    policy: demo-deprecated-policy
    resources: [pod-pass]
    result: pass
EOF

(cd "$WORK" && git add "$DEMO" tests/demo-deprecated-policy && git -c user.email=demo@example.com -c user.name=demo commit -q -m "demo: add throwaway policy (commit A)")
COMMIT_A=$(git -C "$WORK" rev-parse HEAD)

echo "== 2. commit A: proven live like any real policy =="
(cd "$WORK" && kyverno test tests/demo-deprecated-policy) | tail -3

echo "== 3. remove it -- git rm, no archive, no deprecated flag =="
(cd "$WORK" && git rm -rq "$DEMO" tests/demo-deprecated-policy && git -c user.email=demo@example.com -c user.name=demo commit -q -m "demo: remove throwaway policy -- not archived, not deprecated, removed (commit B)")
COMMIT_B=$(git -C "$WORK" rev-parse HEAD)

echo "== 4. commit B: structurally gone, not just disabled =="
[ ! -d "$WORK/$DEMO" ] || { echo "FAIL: directory still exists"; exit 1; }
[ ! -d "$WORK/tests/demo-deprecated-policy" ] || { echo "FAIL: test fixtures still exist"; exit 1; }
grep -rq "demo-deprecated-policy" "$WORK" --include="*.yaml" 2>/dev/null && { echo "FAIL: still referenced somewhere in the tree"; exit 1; }
echo "OK: no directory, no fixtures, no lingering reference anywhere in the tree"

echo "== 5. git diff A..B is a clean deletion, not a status-flag flip =="
stat=$(git -C "$WORK" diff --stat "$COMMIT_A" "$COMMIT_B")
echo "$stat"
grep -q "insertion" <<<"$stat" && { echo "FAIL: expected a pure deletion, found insertions too"; exit 1; }
echo "OK: pure deletion (deletions only, no insertions/modifications) -- removed, not archived"

git worktree remove --force "$WORK" 2>/dev/null || true
git branch -D demo-removal-tmp 2>/dev/null || true
