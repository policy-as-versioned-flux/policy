# policy

The versioned policy source (PRD §5.1). Tagged semver releases of this repo
*are* the dependency consumers pin — see the hub repo's
[CONTEXT.md](https://github.com/policy-as-versioned-flux/policy-as-versioned-flux/blob/main/CONTEXT.md) and
[ADR-0001](https://github.com/policy-as-versioned-flux/policy-as-versioned-flux/blob/main/docs/adr/0001-transport-signed-git-tags-gitsign.md)/[ADR-0002](https://github.com/policy-as-versioned-flux/policy-as-versioned-flux/blob/main/docs/adr/0002-adoption-pinned-plus-renovate-pr.md).

```
workloads/kyverno/<policy-name>/   ValidatingPolicy (CEL) + kustomization.yaml
                                    (nameSuffix + policy-version self-selector,
                                    substituted from one value — PRD §6.4)
rationale/<policy-name>/            the "why": rationale.md
tests/<policy-name>/                kyverno test fixtures (pass/fail/skip =
                                    worked examples — the "testable" -able)
```

Three worked examples (CONTEXT.md, lane-keeping vs gate):

- `require-department-label` — `validationActions: Audit` at launch (v1.0.x),
  promoted to `Deny` at v2.0.0 (an Audit→Deny promotion — CONTEXT's
  semver-major example).
- `require-known-department-label` — `validationActions: Deny` from launch,
  the gate. Its known-department set widened at v2.1.1 (a patch).
- `require-owner-annotation` — `validationActions: Audit`, new at v2.1.1 (a
  minor addition).

Run `./verify.sh` to check out every policy currently in the tree
end-to-end (`kyverno test` fixtures + kustomize version substitution, and
that every policy in the release agrees on one version) — no cluster
needed. Run `./verify-live.sh` against a live cluster (`fleet/up.sh`) to
see the enforcement-action difference for real: the Audit policy reports a
failure but admits the pod, the Deny policy refuses admission outright.

## Releases

| Tag | Bump | What changed |
|---|---|---|
| `v1.0.1` | — | `require-department-label` (Audit) + `require-known-department-label` (Deny) launch. (`v1.0.0` exists but its own release run failed — see its CI log — content is identical to `v1.0.1`.) |
| `v2.0.1` | major | `require-department-label` promoted Audit → Deny. (`v2.0.0` exists but was accidentally SSH-signed, not gitsign-signed — content is identical to `v2.0.1`.) |
| `v2.1.1` | minor + patch | new `require-owner-annotation` (Audit); `require-known-department-label`'s known-department set widened (`+legal`). |

Two tags per "real" release exist for `1.0` and `2.0` because of bootstrap
mistakes (a CI bug, then a signing-config regression) on a repo with no
external consumers yet at the time — each is left in place, not deleted,
because the tag-immutability ruleset (below) means fixing forward is the
only option once *anyone* might depend on a tag, so the pattern is
established honestly from the start rather than special-cased later.

## Releasing

`.github/workflows/release.yml` runs on every `v*.*.*` tag push — see
ADR-0001 in the hub repo. Release tags are additionally protected by a
[repository ruleset](https://github.com/policy-as-versioned-flux/policy/rules)
blocking deletion and force-updates on `refs/tags/v*` (immutability, defence
in depth alongside the commit pin).
