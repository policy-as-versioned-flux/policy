# require-s3-bucket-encryption

**Risk mitigated:** data at rest in an S3 bucket is recoverable by anyone with access to the
underlying storage (a misconfigured snapshot, a compromised AWS account, a lost/stolen backup)
unless server-side encryption is explicitly configured.

**Intent:** security-enforcing. Cloud plane, same engine, same coexistence pattern as the
workload plane (ADR-0004) -- a Crossplane `BucketServerSideEncryptionConfiguration` CR is judged
at admission exactly like a Pod, via the same versioned `mycompany.com/policy-version` label.

**Why Deny, not Audit:** encryption-at-rest for data storage is squarely inside CONTEXT's gate
criterion ("access control, data classification/protection, cryptographic key management") --
this is the real thing, not the workload plane's demonstrator gate.

**NIST SP 800-53r5 control:** **sc-28** (Protection of Information at Rest) -- primary. Also
touches au-9, ca-9.1, cm-3.6, sc-13, sc-28.1, sc-7.10, si-7.6 (recorded, not separately gated).

**Provenance:** harvested from
[`controlplaneio/collie`](https://github.com/controlplaneio/collie)'s
`AWS/S3/Policies/s3-bucket-server-side-encryption-enabled.yaml` and its control mapping in
`AWS/S3/S3-component-definition.yaml` (Apache-2.0, © ControlPlane). The CEL body is hand-authored,
not a rewrite of collie's Kyverno `ClusterPolicy` YAML -- and it targets a different CRD than
collie's original: collie predates Crossplane's current namespaced, upjet-generated AWS
provider-family (`s3.aws.m.upbound.io`), where encryption is its own resource
(`BucketServerSideEncryptionConfiguration`, `spec.forProvider.rule[]`), not a nested field on
`Bucket` itself the way collie's legacy `s3.aws.crossplane.io/v1beta1` assumed. Only the *intent*
(the control, the "why") is harvested; the policy body and target CRD are rebuilt for what's
actually current (ADR-0004: "take as data, build the CEL body").

**Ethos:** default-safe. Storage should be encrypted unless someone made a deliberate, reviewed
decision that it shouldn't be -- the gate exists so that decision can never be silent.

**Disagreement:** raise a pull request against this policy -- not an out-of-band exemption
request.

Dated: 2026-07-14. Reviewed: 2026-07-14.
