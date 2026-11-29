---
name: spec-audit
description: "Check an implementation against its spec in docs/specs/: finds missing requirements, deviations, scope creep and unverified risks, then closes the spec out as done if everything matches. Use when the user says 'spec-audit' or asks whether the code matches, implements or follows a spec."
---

### Workflow: spec-audit

The audit runs on the implementation branch once it's pushed with a **draft** PR open, before the PR is marked ready for review. Findings are fixed on the same branch instead of in a follow-up PR, and the PR number is known for the close-out. The human's GitHub review then covers design and taste, not spec compliance.

#### 1. Inputs
- Spec: the number or path the user gives; otherwise the spec in `docs/specs/` that isn't `done` and matches the current branch (`spec/NNNN-…`). Ask if more than one fits.
- Changes, unless the user gives a range: all three of
  - committed on the branch: `git diff $(git merge-base HEAD <default>)` (also covers staged and unstaged edits to tracked files)
  - untracked new files: `git ls-files --others --exclude-standard`; read them in full, since `git diff` never shows them
  - on the default branch itself, the merge-base is HEAD, so the uncommitted changes are the whole implementation
- Never conclude "nothing is implemented" before checking all three.
- Already merged (on the default branch, nothing uncommitted, the work in earlier commits): say the audit is late, find the commits with `git log` (PR titles, the spec number), and audit their combined diff.
- Status: a `done` spec is closed, so say so and stop. Status names follow the repo's convention when it defines one (e.g. `GUIDELINES.md`: `draft` → `approved` → `done (#PR)`); otherwise `draft` → `done`.
- One spec, one PR. If the spec's Plan spans several PRs and only some steps are implemented, audit those steps and Verification items, report the rest as not yet due, and don't close the spec. Recommend splitting such specs in future.
- The implementation usually comes from another agent: judge it only against the spec, and treat anything the spec doesn't ask for as Extra, however reasonable it looks.

#### 2. Audit (read-only)
- Go through every item in the spec's sections, whatever the headings are (scope, design decisions, plan, verification), and mark each one:
  - **met**, with `file:line` evidence
  - **missing**: not implemented
  - **deviated**: implemented differently than decided; say how
- Non-goals: flag any code that implements one.
- Extra: flag changes that no spec item covers (scope creep), ignoring trivial fixups.
- Verification: each item needs a matching test, check or documented manual step in the diff. Never run tests to prove it. Items only a human can confirm (manual passes, `analyze`/test runs not recorded anywhere, coverage comparisons) go in a checklist for the user: they count as met once the user confirms them, and stay **unclear** until then.
- Read-only commands that the spec's Verification spells out (`find … | wc -l`, `grep …`) may be run: they're checks, not tests.
- Don't review code quality or bugs; that's `/code-review` and `/ponytail-review`.
- Base every finding on the code you read. If an item can't be judged from the diff, mark it **unclear** with why.

#### 3. Outcome
- **Everything met, nothing extra, no non-goal hits, nothing unclear:** close the spec out on the branch, so the close merges with the PR:
  - Status: the repo's done format if it has one, otherwise `done (#PR)`. Take the number from `gh pr view --json number`; never use a release version. If no PR exists yet, don't guess one: report the audit as clean and tell the user to open a draft PR and re-run, or set plain `done` if the work won't go through a PR.
  - Remove the Plan section, and fix any text that pointed at it ("Step 2 …").
  - These are the only edits this skill makes. Reply with one line and the file link.
- **Anything else:** change nothing. Report a table (item | status | evidence or gap), then the human checklist, then the decisions the user has to make: fix the code, or record the deviation as a decision in the spec (it isn't `done` yet). Then stop and wait.
- When the user records a deviation in the spec, use their reason. If they didn't give one, ask; never write a rationale for them.
