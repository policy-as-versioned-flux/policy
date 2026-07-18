# require-rds-multi-az

**Risk mitigated:** a single-AZ RDS instance has no automatic failover -- an availability-zone
outage takes the database down until someone manually restores from backup.

**Intent:** consistency-enforcing (availability/operational, not data-protection). Cloud plane,
same engine and coexistence pattern as the workload plane.

**Why Audit, not Deny:** this is an availability nudge, not "may this resource exist" -- not every
workload needs Multi-AZ (a dev/throwaway database legitimately doesn't), so a hard Deny would
block legitimate single-AZ use cases. Lane-keeping, same tier as the workload plane's
`require-department-label` at launch: report broadly, let teams justify exceptions via PR, gate
only what's truly non-negotiable (that's `require-s3-bucket-encryption`'s job).

**NIST SP 800-53r5 control:** **cp-10** (Information System Recovery and Reconstitution) --
primary. Also touches cp-6.2, sc-5.2, sc-36, si-13.5 (recorded, not separately gated).

**Provenance:** harvested from
[`controlplaneio/collie`](https://github.com/controlplaneio/collie)'s
`AWS/RDS/Policies/rds-multi-az-support.yaml` and its control mapping in
`AWS/RDS/RDS-component-definition.yaml` (Apache-2.0, © ControlPlane). Rebuilt for Crossplane's
current namespaced, upjet-generated AWS provider-family: `rds.aws.m.upbound.io/v1beta1, kind:
Instance` (collie's legacy policy matched bare `RDSInstance`, the older `database.aws.crossplane.io`
kind), field `spec.forProvider.multiAz` (flat boolean -- collie's own rule matched the identical
flat shape, `spec.forProvider.multiAZ`; only the field's casing differs, not its structure).
**Correction (2026-07-18, wave-2 audit)**: this note previously claimed collie's rule described a
nested object -- checked directly against collie's source at the pinned commit (`d2486af`,
`AWS/RDS/Policies/rds-multi-az-support.yaml`), and it's flat there too. Rebuilt for the namespaced
CRD, not because the field's shape needed correcting. Only the *intent* is harvested, per ADR-0004.

**Ethos:** proportionality. Not every database needs the same bar -- this stays a nudge precisely
so it doesn't force a one-size-fits-all cost onto workloads that genuinely don't need it, while
still making the gap visible to whoever's accountable for it.

**Disagreement:** raise a pull request against this policy (e.g. to promote to Deny for
production-tier databases specifically) -- not an out-of-band exemption request.

Dated: 2026-07-14. Reviewed: 2026-07-14.
