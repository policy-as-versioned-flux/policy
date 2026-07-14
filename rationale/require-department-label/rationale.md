# require-department-label

**Risk mitigated:** cost and ownership are unattributable — a workload with no
owning department cannot be charged back, contacted at incident time, or
included in a decommission sweep.

**Intent:** consistency-enforcing, not security-enforcing.

**Ethos:** attribution, not blame — the point is to make cost/ownership visible so problems get
fixed, not to punish a team for an unlabelled Pod. "Purposeless policy is potentially practically
pointless policy" (the thesis) is the bar this policy has to clear, restated every time it's
reviewed, not just at launch.

**v1.0.x — Audit, not Deny:** launched as lane-keeping so the estate could
adopt the label gradually via the versioned dependency, never blocked at
admission while adoption was low. An unlabelled workload was an operational
nuisance, not "whether the workload may exist at all" (the mea-culpa's gate
criterion) — a hard Deny at launch would have repeated the opaque-gate
mistake the thesis explicitly walks back.

**v2.0.0 — promoted to Deny:** this is this project's worked example of the
"Audit → Deny promotion" major-bump case (CONTEXT.md's semver definition),
compressed onto one demo timeline rather than a real adoption window. The
promotion criterion in a real estate is adoption velocity crossing a
threshold (the "measurable" pillar's PolicyReport pass-rate, not a vibe) —
once most of the estate already carries the label voluntarily, the residual
unlabelled minority is exactly the "opt in, then get held to it" pattern a
gate is for, and the Audit report history is the evidence a reviewer needs
to approve the promotion PR.

**Disagreement:** raise a pull request against this policy (e.g. to exempt a
resource kind, or demote back to Audit) — not an out-of-band exemption
request.

Dated: 2026-07-14. Reviewed: 2026-07-14.
