# DaySpark Agent Factory

GitHub Issues drive T3 Code agents. A person decides what to build and why, in
the Issue. The factory decides how it gets built: it claims the Issue, starts an
agent in an isolated worktree, runs the checks, opens a pull request, watches CI,
repairs failures and requested changes, and stops at a human for review and
merge. It never merges.

```
Issue (agent-ready)
   │  factory-dispatch, every 5 minutes
   ▼
factory-issue run  ── one per Issue attempt ───────────────────────────────┐
   analyze ─► implement (worktree, pool `dev`, ≤2)                          │
     ─► verify locally (pool `local-flutter`, 1 at a time)                 │
     ─► open PR (Closes #N, non-draft, against main)                       │
     ─► wait CI ─► repair failing checks (≤2) ─► wait CI                   │
     ─► agent-review + comment on the Issue                               │
     ─► review loop: repair requested changes, re-verify, re-wait CI      │
     ─► stop: merged / closed / awaiting-human                            │
                                                                            │
factory-stats, daily 09:00 ── reads the ledger, prints effectiveness ──────┘
```

## What is automated

| Step | Who | Where |
| --- | --- | --- |
| Discover and claim work | `factory-dispatch` | every 5 min, one run at a time |
| Avoid double assignment | label + durable `store` counter | Issue labels, `factory/attempt/<key>` |
| One workspace per Issue | T3 worktree workspace | `~/.t3/worktrees/...`, branch `agent/issue-N-*` |
| Dependency ordering | `Depends on #N` in the Issue body | held at `agent-blocked`, retried |
| Analysis, implementation, tests | agent thread | the worktree |
| PR creation | agent | `full-access`, one branch, `Closes #N` |
| Local verification | workflow step, pool 1 | worktree, same gates as CI |
| CI wait + repair | `pullRequests.wait` + agent | ≤2 repair rounds |
| CI failure logs | `gh run view --log-failed` | fed back to the agent |
| Review feedback | new reviews/comments since last cycle | agent repairs, re-verifies |
| Recovery after restart | durable run journal + dispatch sweep | orphaned `agent-running` requeued |
| Effectiveness stats | `factory-stats` | `store` ledger, daily |

## Issue states

One Issue, one label at a time. Dispatch only ever claims the first two.

| Label | Meaning | Set by |
| --- | --- | --- |
| `agent-ready` | queued; anyone may claim it | a person (the Issue template) |
| `agent-blocked` | waiting on `Depends on #N`; re-checked every 5 min | dispatch / the run |
| `agent-running` | claimed; a run owns it | dispatch |
| `agent-review` | PR green, waiting for a person | the run |
| `needs-human` | stopped for a decision or a broken pipeline | the run |
| `done` | merged | the run |

`needs-human` is a hold, not a terminal state: removing it and restoring
`agent-ready` re-queues the Issue.

## What stays human

- **Product decisions.** The agent stops and comments when an Issue contradicts
  the spec or needs a product call it cannot make.
- **Review and merge.** Every PR ends at `agent-review` for a person. The factory
  never merges, bumps versions, tags or releases.
- **Protected assets.** Signing keys, secrets and user configuration are out of
  scope in the implementer brief and never touched.

## Bounds (by design, not by accident)

- **Concurrency.** Dev agents: `FACTORY_DEV_LIMIT` (default 2). The full Flutter
  suite: pool `local-flutter`, limit 1 — no two agents run it at once. Android,
  iOS and desktop builds do not run on this machine at all: they are CI jobs, one
  per pull request, so they never contend with a local agent.
- **Retries.** A dead attempt is requeued by dispatch; after `FACTORY_MAX_ATTEMPTS`
  (default 3) the Issue goes to `needs-human`.
- **CI repair.** At most 2 rounds per phase; after that the Issue goes to
  `needs-human` with the failing log attached.
- **Review loop.** 5 cycles of 15 minutes; then the PR is handed back.

## Install

```sh
tool/agent_factory/install.sh --check   # prerequisites only
tool/agent_factory/install.sh           # symlink into ~/.t3/workflows and smoke-test
```

Workflows are a T3 Code Labs feature. If they are off the installer stops and
tells you to enable Settings → Labs → Workflows; re-run it with
`FACTORY_ENABLE_WORKFLOWS=1` to have it set the Labs key for you (then restart
T3 Code). The source lives in this repository
(`tool/agent_factory/workflows/factory.ts`); the installer symlinks it into
`~/.t3/workflows/factory.ts` so edits here reload the running server.

Requires: T3 Code desktop (0.1.13+), `gh` authenticated, Flutter on `PATH`, and
this repository registered as a T3 Code project.

## Operate

```sh
t3 workflow list                       # all runs, newest first
t3 workflow show <run>                 # steps, agent threads, failure detail
t3 workflow questions                  # anything waiting on a human
t3 workflow resume <run>               # after fixing a paused step
t3 workflow cancel <run> --reason "…"  # stop a run
t3 workflow store list factory/        # the ledger and attempt counters
```

Pausing points: a failed `step` or an agent that gave up pauses the run; a
`step` is fixed and resumed, never silently retried over a real failure.

## Environment

| Variable | Default | Meaning |
| --- | --- | --- |
| `FACTORY_PROJECT` | `~/Desktop/Code/dayspark` | repository path |
| `FACTORY_REPO` | `liuchangchxy/dayspark` | `owner/name` |
| `FACTORY_BASE_REF` | `origin/main` | worktree base |
| `FACTORY_BASE_BRANCH` | `main` | PR target |
| `FACTORY_MODEL` | `group/nas-deepseek[1m]` | agent model id |
| `FACTORY_EFFORT` | `medium` | agent reasoning effort |
| `FACTORY_DEV_LIMIT` | `2` | concurrent dev agents |
| `FACTORY_MAX_ATTEMPTS` | `3` | retries per Issue |
| `FACTORY_POLL` | `5 minutes` | dispatch interval |
| `FACTORY_LEDGER_ISSUE` | (off) | Issue number for the daily stats comment |

## Case handling, in outline

`factory-issue` is the whole lifecycle of one attempt:

1. **Read** the Issue, set the run's title, subject and tags so `t3 workflow
   list --subject <issue>` finds it.
2. **Dependencies.** Every `Depends on #N` / `Blocked by #N` / `依赖 #N` clause
   is resolved; if any target is open the run comments once, sets
   `agent-blocked` and stops. Dispatch retries it.
3. **Implement** in a worktree under pool `dev` (≤ `FACTORY_DEV_LIMIT`). The
   returned JSON is validated: branch, PR URL, worktree path, summary.
4. **Verify locally** under pool `local-flutter` (limit 1): pub-get, the three
   static gates, `gen-l10n`, `dart analyze .`, `flutter test`. Failures are fed
   back to the same thread for at most two repair rounds.
5. **Wait for CI.** `pullRequests.wait … until: "checks"`. Failing checks are
   read with `gh run view --log-failed`, fed to the agent, and re-waited, for at
   most two rounds.
6. **Hand off.** Green CI sets `agent-review`, comments the PR and summary, and
   the run enters the review loop.
7. **Review loop**, up to 5 × 15 minutes: new reviews/comments since the last
   cycle are handed to the agent; it repairs, the branch is re-verified and CI
   re-waited. A merge ends the run as `merged`; a close ends it as `closed`;
   no merge inside the window ends it as `awaiting-human`.

Every branch writes the ledger, so `factory-stats` can report what actually
happened per attempt: start, implement, verify, PR, CI-green, end, repair rounds
and the time each phase took.

## The effectiveness ledger

Every attempt writes one row to `store` under `factory/ledger/<key>/<attempt>`:
queue time (filing → first agent turn), start, implemented, verified, PR opened,
CI green, end, status, repair rounds, local-verification seconds, CI-wait
seconds, agent turns, and human interventions (rounds where a person wrote
feedback the factory acted on). `factory-stats` summarizes it daily. The metric
is **valid product delivery** — merged, verified work — not lines changed or
agent count.

## Known limits of this version

- **Issue triggers are label-polled.** T3 0.1.13 exposes `issues.opened` and
  `pullRequests.opened` triggers, but a label change is not an "opened" event, so
  dispatch polls on a timer. This is the smallest supported mechanism; it needs
  no webhook or extra service.
- **The PR author is the agent's identity.** Implementation runs `full-access`
  because pushing and opening a PR need it. The blast radius is bounded by the
  brief, one branch, and human review — not by the sandbox.
- **Review comments are read from reviews and issue-level comments**, not inline
  threads; inline suggestions are summarized by `gh pr view` and may need a human
  to restate. Extend `freshFeedback` when that proves too coarse.
- **The Flutter suite is the only local gate.** The workflow runs pub-get, the
  static guards, `gen-l10n`, `dart analyze .` and `flutter test` in the worktree;
  platform builds (iOS/Android/macOS) run in CI on the stack root, not locally.
- **CI wait is derived from ledger timestamps, not a stopwatch.** A workflow body
  replays after every wait, so a `Date.now()` span around a wait would read zero;
  `factory-stats` uses `verifiedAt` → `ciGreenAt` instead.
- **A GitHub outage pauses dispatch rather than dropping work.** A step that
  cannot reach GitHub pauses its run; T3 resumes it on the default schedule
  (5/20/80 minutes) and the next 5-minute tick starts a fresh one. Nothing was
  claimed or half-claimed when this was observed on 2026-12-10.
- **`humanInterventions` counts written feedback, not silence.** A human who
  merges without commenting is recorded as a merge, not as an intervention.
- **"Stack metadata" here is `github.base_ref`, not GitHub's Stacked PRs API.**
  This repository's pull requests expose no `stack` field (`stack: absent`), so
  the `tier` job decides the layer from the base branch: `main` (or a push) is the
  stack root, anything else is a stacked layer. If GitHub exposes the stack field
  later, `tier` is the one place to switch.
- **A stacked PR only runs the new CI once its branch contains the new
  `ci.yml`.** GitHub runs a `pull_request` workflow from the pull request's own
  merge commit, so #126/#127/#128 (branched before this change) still show no
  checks until they are rebased onto a base that has it. The probe PR proved the
  trigger itself works; it does not retroactively apply to those branches.
- **A macOS job can be cancelled before it starts.** Twice on 2026-12-10 a
  `build-macos` job sat `queued` for exactly 15 minutes with **zero steps
  executed**, then came back `cancelled` — GitHub could not allocate a
  `macos-latest` runner. That is runner supply, not a code or config defect: the
  other eight jobs in the same run passed, and re-running from that run got a
  runner. There is no workflow setting that fixes it; the `test` gate correctly
  fails rather than passing on a build that never ran.
