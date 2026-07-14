# Advisory metadata schema

The five fields CONTEXT.md's "Advisory metadata" glossary entry names --
`created`, `lastReviewed`, `rationale`, `risk`, `ethos` -- and exactly where
each one lives. Read by humans and the agent governance layer (issue 23)
only. **Never consumed by the engine** -- see `verify-determinism.sh` for
the check that proves it, and the "Why this is safe" section below for why
that check can be simple.

| Field | Lives in | Format |
|---|---|---|
| `created` | `metadata.annotations["mycompany.com/created"]` on the `ValidatingPolicy` | `YYYY-MM-DD` |
| `lastReviewed` | `metadata.annotations["mycompany.com/last-reviewed"]` | `YYYY-MM-DD` |
| `rationale` | `rationale/<policy-name>/rationale.md`, the whole document | prose |
| `risk` | `rationale.md`, the **Risk mitigated:** section | prose, one paragraph |
| `ethos` | `rationale.md`, the **Ethos:** section | prose, one paragraph -- the *values* this policy expresses, distinct from the mechanical risk it closes |

Cloud-plane policies (issue 17) add two more, harvest-specific fields on
the same `rationale.md`, not part of the core five:
- **NIST SP 800-53r5 control:** the control-id(s) this policy implements.
- **Provenance:** what was harvested from collie vs. rebuilt.

## OSCAL mapping

These carry over directly into OSCAL (the "measurable" pillar's cloud-plane
carrier, ADR-0009):
- `created`/`lastReviewed` → a component-definition's
  `metadata.last-modified` / a `party`'s review cadence.
- `rationale`/`risk`/`ethos` → `control-implementation.description` /
  `implemented-requirement.description` prose fields.
- The NIST control-id → `implemented-requirement.control-id` directly (this
  is *why* cloud-plane policies record it explicitly, workload-plane
  policies don't need to).

## Why this is safe (ADR-0006, determinism)

Kyverno's CEL evaluation context for a `ValidatingPolicy`'s `matchConditions`
and `validations` exposes exactly `object`, `oldObject`, `request`,
`authorizer` -- the *admission target* and the request around it. There is
no `self`/`policy` variable exposing the `ValidatingPolicy` object's own
`metadata` to its own CEL body. A policy **cannot** read its own
`created`/`lastReviewed`/annotations even if someone tried to write CEL
that does -- it's not a discipline being asked of policy authors, it's a
structural property of the API. `verify-determinism.sh` is a static,
defence-in-depth check (grep, not a runtime property test) on top of that
guarantee -- see the script for exactly what it checks and why a static
check is still worth having even though the deeper guarantee already holds.
