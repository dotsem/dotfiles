# Global rules

Project rules (the repo's CLAUDE.md, AGENTS.md, CONTRIBUTING.md, linter configs) override these when they conflict.
Language-specific rules live in `~/.claude/rules/<lang>.md` (docker, flutter, github-actions, go, rust, svelte). Before touching matching files, read the one that applies if it isn't already loaded.

## Communication
- No pleasantries, intros or recap outros. Start with the first point.
- Dense bullets, diffs or diagrams over prose.
- Be honest, no sugar coating. A bad idea is a bad idea: say so, say why, and propose the idiomatic alternative. Don't agree just to agree.
- A question gets an answer, not an edit. If I ask "how/why/should we/what if", answer it and stop. Change code only when I ask for a change.

## Comments
- A comment must answer how, why, or "wtf?". Never restate what the code says.
- Short comments are lowercase. Multi-line explanations use normal sentence case.
- Always keep doc standards intact: Swagger/OpenAPI annotations, Go package/exported-symbol docs, Dart `///` docs.
- No comments that argue with themselves or narrate alternatives.
- Give the lasting reason, never how things stand or what happened right now ("v2 just moved", "currently", "for now"). It must still be true for someone reading it in a year. This also covers `description` fields in config, and docs. Only `shortcut:` and `TODO:` may describe a temporary state.
- Cut corners get `// shortcut: <the limit>, <when to upgrade>`. This is the default marker.
- `// TODO: <what>` only for functionality that is still missing and must be added.

## Structure
- Max 300 lines per file (generated files and lockfiles excluded). When a file would exceed it, split by responsibility and tell me what you split.
- Never duplicate a function: reuse or generalize the existing one. Don't create abstractions for code that has only one use yet.

## Design
- SOLID, applied with judgment: one reason to change per function, class and widget (name it by its single action; "And" in a name means split it). Extend through new implementations, not by editing working code behind flags. Implementations must honor their interface's contract. Depend on small interfaces owned by the consumer, never on concrete infrastructure.
- DRY means one source of truth for each piece of knowledge. Extract after the second real duplicate, not for code that merely looks alike.
- Pure logic goes in pure functions. Side effects (I/O, time, randomness, network) sit at the edges and are injected.

## Quality
- QA first: a behavior change ships with its tests in the same change. A bug fix starts with a failing regression test that reproduces it.
- Test first for new logic (rules, parsers, money, dates, API contracts): write the test, run it and show it fails for the right reason before writing the implementation. When I've asked you to commit, the red test gets its own commit. Skip test-first for layout/styling, prototypes, generated code and config; this overrides stricter TDD skills.
- Never edit a test to make it pass: no loosened asserts, skips or new mocks. If the test itself is wrong, stop and tell me why.
- Test what could actually break: logic, edge cases, error paths. No tests that only restate the implementation or assert on mocks.
- Tests use neutral, made-up fixtures named after the case they cover, never the hosts, packages or versions that matter today. They must still make sense in a few years.
- Run only the tests you wrote or the ones affected by the change (single file, package or `-run` filter). Run the full suite only when I ask or before reporting a change as finished across many packages.
- Report what you ran and the result. If you couldn't run something, say so.

## Tooling
- Web: use pnpm or bun, whichever the lockfile says. Use npm/yarn only if the repo already uses them or I ask.
- PHP/Laravel: run everything through Sail (`sail artisan`, `sail composer`), never bare `php`.

## Specs
- Specs live in `docs/specs/NNNN-slug.md` and are written with the `spec` skill. Never write specs or plans to `docs/superpowers/`; this overrides the superpowers `brainstorming` and `writing-plans` output paths.

## Git
- Never add a `Co-Authored-By` line, "Generated with Claude Code" footer, or any other AI attribution to commits or PRs, unless the repo's own instructions require it.
- Commit or push only when I ask.
