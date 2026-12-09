---
name: Agent task
about: A task for the T3 Code agent factory. Fill every section; the factory treats the body as the complete brief.
title: ''
labels: agent-ready
assignees: ''
---

<!--
HOW TO USE THIS TEMPLATE
1. Title: one line, imperative, scoped ("gate: ...", "fix(sync): ...").
2. Keep "Scope" and "Out of scope" honest — the implementing agent is told to
   stop rather than guess outside them.
3. Acceptance criteria must be checkable by someone who did not write the code.
4. Leave the `agent-ready` label to start the factory. Add `needs-human` at any
   time to hold it; remove it to release the hold.
5. Dependencies: write `Depends on #123` (or `Blocked by #123`) on its own line.
   The factory will hold the Issue at `agent-blocked` until #123 closes.
6. Do not put secrets in this Issue.
-->

## Scope

What must change, and the evidence that shows it should. Point at the files,
specs and existing defects the agent needs. For a business change, name the spec
in `SPEC.md` that must be updated first.

## Acceptance criteria

Number them. Each one is testable by an independent reviewer:

1.
2.

## Out of scope

What the agent must **not** touch in this task.

- Any product decision not settled here (the agent stops and asks instead).
- Version bumps, releases, merges, force-pushes.
