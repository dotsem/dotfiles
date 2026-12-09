---
name: uts
description: "Up to speed: a short, evidence-based overview of what the project is about, what is done and what is left, for picking up a dormant project. Use only when the user says 'uts' or '/uts'."
disable-model-invocation: true
allowed-tools: Bash(~/.claude/skills/uts/gather.sh)
---

### Workflow: uts

1. Run `~/.claude/skills/uts/gather.sh` from the project root. Sections that are missing mean the source doesn't exist; don't mention them.
2. Answer with this and nothing else, max 10 lines, dense bullets:

```
Working on: <one line, from specs, branch names and recent commits>
Done:       <3-5 bullets, from recent commits and `done` specs>
In flight:  <uncommitted changes, stashes, unmerged branches, open PRs/issues, non-done specs>
Next:       <only items traceable to the output above, else "unclear">
Suggest:    <one line, your own suggestion for the first move>
Dormant:    <N days>
```

- Never invent a todo. No evidence means `unclear`.
- Don't read further files unless the user asks; this is a quick-read summary.
