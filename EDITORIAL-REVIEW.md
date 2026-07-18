# Editorial review process

The human-governance layer (CONTEXT.md, borrowed from the GDS Way; ADR-0006/0007). Every accepted
policy is **dated**, **regularly reviewed**, and **deleted if no longer defensible**:

> Not archived. Not deprecated. Removed.

Three things can happen to a policy, and **all three are a reviewed pull request against this
repo -- never an automated or time-triggered action** (ADR-0006: no expiry dates, no scheduled
jobs, no bot that flips `Audit`→`Deny` or deletes a directory on a cron). A human proposes the
change, another human reviews it, `verify.sh`/`verify-determinism.sh` gate the PR the same as any
other change to this repo.

## Review

`mycompany.com/last-reviewed` (`ADVISORY-METADATA.md`) is a date a human set by hand, in a PR,
the last time they looked at this policy and confirmed it still earns its place. There's no
tooling here that bumps it automatically -- doing so would make the field mean "the CI ran today,"
not "a human thought about this today," which defeats the entire point (CONTEXT.md: "informed
debate," not "emotional and anecdotal" or, just as bad, mechanical).

## Defence

If a policy's continued existence is challenged (an incident it didn't prevent, a team it's
blocking with no good reason, a control that's since been superseded), the response is a PR:
either defending the policy as-is (updating `rationale.md`'s **Risk mitigated:**/**Ethos:**
sections with why it still holds, bumping `last-reviewed`), or changing it (tightening, widening,
promoting/demoting `Audit`↔`Deny` -- each already has its own semver-bump meaning, CONTEXT.md).
The PR *is* the defence -- there's no separate exemption-request system running alongside it
(CONTEXT.md's "the why" section: disagreement is resolved by a PR to the policy, not an
out-of-band process).

## Removal

Deleting a policy's directory (`workloads/kyverno/<name>/` or `cloud/<name>/`, its
`rationale/<name>/`, its `tests/<name>/`) in a version-bump PR, same as any other change. Nothing
marks it deprecated first, nothing archives it -- it's gone from the tree the moment the PR
merges and a new tag is cut, exactly like any other file deletion in git. Demonstrated in
`demo-removal/` (below): a real add-then-remove sequence, proven by directory-absence checks,
`kyverno test` (nothing left to run against), a tree-wide grep for lingering references, and
`git diff --stat` showing a pure deletion. **Correction (2026-07-18, wave-1 audit)**: this line
previously also claimed a `kustomize build` check runs as part of that proof -- it doesn't;
`demo-removal/run.sh` only mentions `kustomize build` failing on the missing path in a comment,
never actually invokes it. The substantive claim (removal is a structural git deletion) still
holds on the checks the script genuinely runs.

## Demonstrated

`demo-removal/` in this repo is a self-contained runnable proof, not part of the real policy
tree: `./demo-removal/run.sh` creates a throwaway policy, proves it live (`kyverno test`), then
removes it in a second commit and proves it's genuinely gone (not just disabled) -- the same
mechanism a real policy removal PR would use, exercised without touching any of the five real
policies in this repo. See that script's own comments for exactly what it checks.
