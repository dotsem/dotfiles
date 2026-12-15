---
name: spec
description: "Write or close out a spec-first design doc in docs/specs/ for a non-trivial change: reads the code first, resolves open decisions in short question rounds with recommended answers, then writes a lean numbered spec another agent can implement. Use when the user says 'spec' or asks to spec/plan out a change in a file."
---

### Workflow: spec
Purpose: a short, decision-focused spec that a separate implementing agent can follow, written now or for later. The spec is a snapshot, not a living doc.

#### 0. Is a spec worth it?
Write one only if any holds: touches schema or user data, spans several features, has a real alternative worth recording, or will be handed to another agent to implement. Otherwise say so in one line and offer a plan in chat instead.

#### 1. Look before asking
- Read the code the change touches, `CLAUDE.md`/`GUIDELINES.md`, `ROADMAP.md`, and existing `docs/specs/`.
- Specs with `status: done` are background, not instructions; the code wins. Read a done spec only when this change links it, or it appears in `depends`/`supersedes`. Note any spec this one supersedes.
- Facts come from the code. Never ask the user what the repo already answers.
- If the conversation already settled the decisions, skip to step 3.

#### 2. Resolve open decisions in rounds
- At most 3 numbered questions per round. Each carries a recommended answer marked `→`; a bare "yes" accepts every recommendation in the round.
- Ask only about decisions (scope, trade-offs, behaviour), never about facts.
- Stop when no open decisions are left. Don't pad with questions you can answer sensibly yourself; state those as assumptions in the spec.

#### 3. Write the file
- Path: `docs/specs/NNNN-slug.md`, where NNNN is the next free number. A repo that defines another folder or number width in its `CLAUDE.md`/`AGENTS.md` wins; the structure below does not change.
- One spec, one PR. Work that needs several PRs gets one spec per PR, with the overall sequence in `ROADMAP.md`.
- Template. Every spec uses these headings in this order, so tools can parse them. Keep a blank line around every heading, list and code block, so markdownlint passes. Drop a section only when it is marked optional.
  ```markdown
  ---
  status: draft
  pr: []
  depends: []
  supersedes: []
  superseded_by: []
  ---

  # NNNN: <title>

  ## Why
  ## Scope
  ## Design
  ## Risks
  ## Plan
  ## Verification
  ## Assumptions
  ```
- Frontmatter: `status` is `draft`, `approved` or `done`. `pr` lists the implementing PR numbers (set at close-out). `depends`, `supersedes` and `superseded_by` list spec numbers as written in the filename. Never write dependencies as prose.
- Section slots:
  - **Why**: at most 5 bullets, each "problem, then consequence".
  - **Scope**: an `In:` list and an `Out:` list, one line per item. `Out:` is explicit, so the implementer doesn't refactor beyond scope.
  - **Design**: one `### <decision>` per choice that is any of: hard to reverse, surprising without context, a real trade-off, or a constraint the implementer can't find in the code (a business rule, a dependency gotcha). Everything else is one line or nothing. Rejected alternatives are one `Rejected:` line each.
  - **Risks**: at most 5, as `- R1: <risk>`. Drop anything the compiler or linter catches.
  - **Plan**: optional for a single-commit change. Otherwise numbered, commit-shaped steps: `1. type(scope): summary (files)`, listed only where the order matters. File paths belong here only.
  - **Verification**: first one line per observable outcome that defines done, `- A1: <outcome> — <check>`. Then one line per risk, `- R1: <check>`, same IDs and order as Risks. Name the check; never list test cases (the tests are the record). A risk accepted without a check says `accepted, <why>`.
  - **Assumptions**: optional; things decided without asking.
- The spec must stand alone: another agent implements it without this conversation, possibly months later. Spell out every decision made in chat.
- No implementation in prose: no function bodies, call-site tables or before/after diffs. Code only when a snippet of at most 5 lines pins down a contract (a schema, a signature).
- No volatile data (coverage percentages, line counts, per-file metrics, "keep this list in sync" tables): a spec is a snapshot.
- Don't re-explain other specs or docs; link them via `depends`. A contract that stays live (an API reference) is a doc, not a spec: keep it out of `docs/specs/`.
- Size it to the change: target 80 lines, over 150 needs a stated reason, hard limit 300. If the spec reads longer than the code it describes, it has written the code: cut it.

#### 4. Self-check before handing over
- Every user requirement maps to an A-line in Verification, and every risk R-ID has a Verification line with the same ID.
- Design has no function bodies, tables of call sites or volatile numbers; Scope has an explicit `Out:`.
- No placeholders, TBDs, or contradictions with `CLAUDE.md` rules.
- Names and types match the actual code. When the user picks up an older draft for implementation, re-run this check first: the code may have moved since.

#### 5. Hand over
- Reply with the file link, a 3-line summary, and any remaining open questions. Then stop and wait.
- A spec stays `draft` until the user approves it (`approved`), and until `/spec-audit` or close-out marks it `done`. Never start implementing, run git, or spawn subagents from this skill.

#### Closing out (when the user says the work is done)
- Prefer `/spec-audit`: it checks the code against the spec and closes it out only if everything matches. Close out by hand only when the user says to skip the audit.
- Set `status: done` and `pr: [N]` in the frontmatter, with the implementing PR's number, never a release version: the version is unknown at merge time. Without a PR, `pr: []`. Nothing else changes; Plan and the other sections stay.
- Never edit a done spec's body to match later changes. Write a new spec with `supersedes: [old]` and add the new number to the old spec's `superseded_by`. Frontmatter is the only part of a done spec that may change.
- Don't move done specs to an archive folder; links must keep working.
