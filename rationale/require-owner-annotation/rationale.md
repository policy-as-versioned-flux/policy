# require-owner-annotation

**Risk mitigated:** `department` (require-department-label) attributes cost
to a team, but a department isn't pageable at 2am — nobody knows *who*
within a 40-person department to contact for an incident, exemption
request, or decommission call. An `owner` annotation names an actual
point of contact.

**Intent:** consistency-enforcing. New at v2.1.1 — a minor bump, since a
brand new Audit policy can only add fresh PolicyReport entries; it cannot
turn a previously-passing workload's *gate* verdict into a failure
(CONTEXT.md's semver-by-verdict-impact rule — nothing was being judged
against this rule before it existed).

**Why Audit, not Deny:** same as require-department-label's own launch
rationale — this needs an adoption window before any gate is defensible.

**Why an annotation, not a label:** `owner` is expected to be free text
(a name, an email, a Slack handle) — labels have stricter value syntax and
are meant for values you select/query on, not contact strings.

**Ethos:** a policy that pages a human should make it trivial to find that human. This exists so
an incident responder never has to go spelunking through a department roster at 2am.

**Disagreement:** raise a pull request against this policy — not an
out-of-band exemption request.

Dated: 2026-07-14. Reviewed: 2026-07-14.
