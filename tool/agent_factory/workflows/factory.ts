// Agent Factory v1 — GitHub Issues drive T3 Code agents.
//
// Four workflows in one file (the loader ignores folders, so a shared lib
// would need a server restart on every edit; one file keeps reload simple):
//
//   factory-dispatch  every 5 minutes: claim `agent-ready` issues, retry
//                     `agent-blocked` ones whose dependencies are met, recover
//                     issues whose run disappeared, start one `factory-issue`
//                     child run per issue attempt.
//   factory-issue     one issue: analyze -> implement in a worktree -> verify
//                     locally under a resource pool -> open a PR -> wait for CI
//                     -> repair failures -> hand to human review. Never merges.
//   factory-stats     daily: summarize the ledger kept in `store`.
//   factory-selftest  manual: prove the parsing helpers; no GitHub calls.
//
// Install: tool/agent_factory/install.sh (symlinks this file into
// ~/.t3/workflows/ and runs factory-selftest). Docs: docs/factory/README.md.
//
// Paths come from the environment so nothing machine-specific is committed;
// the defaults are what a normal T3 Code install on this repository uses.

import { execFile } from "node:child_process";
import { homedir } from "node:os";

const {
  workflow, step, within, start, runs, store, agent, title, tags, subject, stop,
  every, daily, pullRequests, issues, Tick,
} = T3;

// ---------------------------------------------------------------------------
// Configuration (environment overrides keep machine paths out of the repo).
// ---------------------------------------------------------------------------

const HOME = process.env.HOME ?? homedir();
const PROJECT = process.env.FACTORY_PROJECT ?? `${HOME}/Desktop/Code/dayspark`;
const REPO = process.env.FACTORY_REPO ?? "liuchangchxy/dayspark";
const BASE_REF = process.env.FACTORY_BASE_REF ?? "origin/main";
const BASE_BRANCH = process.env.FACTORY_BASE_BRANCH ?? "main";
const MODEL = {
  instanceId: "claudeAgent",
  model: process.env.FACTORY_MODEL ?? "group/nas-deepseek[1m]",
  options: [{ id: "effort", value: process.env.FACTORY_EFFORT ?? "medium" }],
};
// A PR must be pushed by the agent, which needs the repository's own tooling.
// Bounded by: one branch, no merges, no version bumps, human review before merge.
const RUNTIME = "full-access";
const LEDGER_ISSUE = process.env.FACTORY_LEDGER_ISSUE ?? "";
const DEV_LIMIT = Number(process.env.FACTORY_DEV_LIMIT ?? 2);
const POLL = process.env.FACTORY_POLL ?? "5 minutes";

const issueUrl = (n: string | number) => `https://github.com/${REPO}/issues/${n}`;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function sh(cmd: string, args: string[], cwd?: string) {
  return Effect.promise(
    () =>
      new Promise<string>((resolve, reject) => {
        execFile(
          cmd,
          args,
          { cwd, maxBuffer: 16 * 1024 * 1024, env: process.env },
          (err, stdout, stderr) => {
            if (err) {
              reject(new Error(`${cmd} ${args.join(" ")} failed: ${String(stderr || err.message).slice(-4000)}`));
            } else {
              resolve(String(stdout));
            }
          },
        );
      }),
  );
}

const gh = (...args: string[]) => sh("gh", args);
const now = () => new Date().toISOString();
const secondsSince = (startMs: number) => Math.round((Date.now() - startMs) / 1000);

function labelNames(issue: any): string[] {
  return (issue?.labels ?? [])
    .map((l: any) => (typeof l === "string" ? l : l?.name))
    .filter(Boolean);
}

// `Depends on #12` / `Blocked by #7 and #8` / `依赖 #31` in the issue body.
// A keyword opens one clause, ending at a period or line break; every `#N` in
// that clause is a dependency, so "Blocked by #7 and #8." yields both.
function dependencyKeys(body: string): string[] {
  const out = new Set<string>();
  const re = /(?:depends on|blocked by|after|依赖|前置)([^\n。]{0,200})/gi;
  let m: RegExpExecArray | null;
  while ((m = re.exec(String(body ?? ""))) !== null) {
    const clause = m[1].split(".")[0];
    for (const num of clause.matchAll(/#(\d+)/g)) out.add(num[1]);
  }
  return [...out];
}

function section(body: string, names: string[]): string {
  const lines = String(body ?? "").split(/\r?\n/);
  const startAt = lines.findIndex((l) =>
    names.some((n) => new RegExp(`^#{1,6}\\s*${n}`, "i").test(l.trim())),
  );
  if (startAt < 0) return "";
  const rest = lines.slice(startAt + 1);
  const endAt = rest.findIndex((l) => /^#{1,6}\s+/.test(l.trim()));
  return (endAt < 0 ? rest : rest.slice(0, endAt)).join("\n").trim();
}

// ---------------------------------------------------------------------------
// Ledger (durable per-attempt statistics, keyed so the stats workflow can scan it)
// ---------------------------------------------------------------------------

const Ledger = Schema.Struct({
  key: Schema.String,
  attempt: Schema.Number,
  issueUrl: Schema.String,
  title: Schema.String,
  queuedAt: Schema.String,
  startedAt: Schema.NullOr(Schema.String),
  implementedAt: Schema.NullOr(Schema.String),
  verifiedAt: Schema.NullOr(Schema.String),
  prUrl: Schema.NullOr(Schema.String),
  prOpenedAt: Schema.NullOr(Schema.String),
  ciGreenAt: Schema.NullOr(Schema.String),
  endedAt: Schema.NullOr(Schema.String),
  status: Schema.String,
  repairs: Schema.Number,
  verifySeconds: Schema.Number,
  ciSeconds: Schema.Number,
  // Optional because earlier rows predate them; readers default to 0.
  // agents: agent turns spent on this attempt (implement + every repair).
  // humanInterventions: rounds where a person actually wrote something the
  // factory acted on. A needs-human handoff is recorded in `status`, not here.
  agents: Schema.optional(Schema.Number),
  humanInterventions: Schema.optional(Schema.Number),
  // When the Issue was filed. queuedAt is when the factory claimed it, so
  // queue time is issueCreatedAt -> startedAt, not queuedAt -> startedAt.
  issueCreatedAt: Schema.optional(Schema.NullOr(Schema.String)),
});
type Ledger = {
  key: string; attempt: number; issueUrl: string; title: string; queuedAt: string;
  startedAt: string | null; implementedAt: string | null; verifiedAt: string | null;
  prUrl: string | null; prOpenedAt: string | null; ciGreenAt: string | null; endedAt: string | null;
  status: string; repairs: number; verifySeconds: number; ciSeconds: number;
  agents?: number; humanInterventions?: number; issueCreatedAt?: string | null;
};

const ledgerKey = (key: string, attempt: number) => `factory/ledger/${key}/${attempt}`;

function emptyLedger(key: string, attempt: number, url: string, titleText: string): Ledger {
  return {
    key, attempt, issueUrl: url, title: titleText, queuedAt: now(),
    startedAt: null, implementedAt: null, verifiedAt: null,
    prUrl: null, prOpenedAt: null, ciGreenAt: null, endedAt: null,
    status: "queued", repairs: 0, verifySeconds: 0, ciSeconds: 0,
    agents: 0, humanInterventions: 0, issueCreatedAt: null,
  };
}

function patchLedger(key: string, attempt: number, patch: (cur: Ledger) => Ledger) {
  return store.entry(ledgerKey(key, attempt), Ledger).update((cur) =>
    Option.isSome(cur) ? patch(cur.value) : undefined,
  );
}

// ---------------------------------------------------------------------------
// Local verification: the same static gates CI runs first, plus analyze and the
// full Flutter suite, in the issue worktree. Always inside `local-flutter`
// (limit 1) so two agents never run the suite at once.
// ---------------------------------------------------------------------------

function verify(dir: string) {
  return Effect.gen(function* () {
    const started = Date.now();
    const parts: string[] = [];
    const run = (label: string, eff: any) =>
      Effect.gen(function* () {
        try {
          const out = yield* eff;
          parts.push(`== ${label}: ok\n${String(out).slice(-1200)}`);
          return true;
        } catch (e: any) {
          parts.push(`== ${label}: FAILED\n${String(e?.message ?? e).slice(-6000)}`);
          return false;
        }
      });

    let ok = true;
    ok = (yield* run("flutter pub get", sh("flutter", ["pub", "get"], dir))) && ok;
    for (const p of ["packages/dayspark_contracts", "server", "tool/mcp_stdio_wrapper", "tool/dayspark_cli", "packages/dayspark_recurrence"]) {
      ok = (yield* run(`dart pub get ${p}`, sh("dart", ["pub", "get"], `${dir}/${p}`))) && ok;
    }
    ok = (yield* run("check_whitespace", sh("python3", ["tool/check_whitespace.py"], dir))) && ok;
    ok = (yield* run("scan_hardcoded_paths", sh("python3", ["tool/scan_hardcoded_paths.py"], dir))) && ok;
    ok = (yield* run("version_consistency", sh("tool/check_version_consistency.sh", [], dir))) && ok;
    ok = (yield* run("gen-l10n", sh("flutter", ["gen-l10n"], dir))) && ok;
    ok = (yield* run("dart analyze", sh("dart", ["analyze", "."], dir))) && ok;
    ok = (yield* run("flutter test", sh("flutter", ["test"], dir))) && ok;
    return { ok, log: parts.join("\n\n").slice(-20000), seconds: secondsSince(started) };
  });
}

// ---------------------------------------------------------------------------
// Prompts
// ---------------------------------------------------------------------------

function implementBrief(issue: any, body: string, key: string) {
  const slug = String(issue.title ?? "task")
    .toLowerCase()
    .replace(/[^a-z0-9一-鿿]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 40) || "task";
  const acceptance = section(body, ["Acceptance", "Acceptance criteria", "验收", "验收标准"]);
  const scope = section(body, ["Scope", "范围"]);
  const outOfScope = section(body, ["Out of scope", "Non-goals", "不在范围", "范围外"]);
  return `You are the Implementer in the DaySpark agent factory. Work only on the GitHub Issue below, in this T3 Code thread and its dedicated worktree.

# Issue
${issue.displayKey ?? `#${key}`}: ${issue.title}
${issue.url}

${body}

${acceptance ? `# Acceptance criteria (from the issue)\n${acceptance}\n` : ""}${scope ? `# Scope\n${scope}\n` : ""}${outOfScope ? `# Out of scope (do not touch)\n${outOfScope}\n` : ""}# Repository rules
- Read docs/START_HERE.md, AGENTS.md and CLAUDE.md first, then the specs they point to for the area you touch. For business changes update the governing spec (SPEC.md and its links) before tests and code.
- Keep existing business capabilities and data semantics. A database schema change needs a data-preserving migration and migration tests. Signature and user configuration are protected assets.
- Prefer existing tools and mature approaches; read the code before writing it. Use .codegraph/ if present.
- Preserve all existing tests and assertions. Never delete or weaken a test to get green.
- Do not bump the version, tag, release, publish, merge, force-push, rewrite history, or delete user data, caches or worktrees.
- Run in this worktree: flutter pub get (and dart pub get in the five sub-packages), python3 tool/check_whitespace.py, python3 tool/scan_hardcoded_paths.py, tool/check_version_consistency.sh, flutter gen-l10n, dart analyze . (zero issues), flutter test (all green).
- Commit in the repository's message style. Create branch agent/issue-${key}-${slug} from ${BASE_REF}, push it, and open ONE non-draft pull request against ${BASE_BRANCH} whose body follows .github/PULL_REQUEST_TEMPLATE.md, ends with "Closes #${issue.key}", and states exactly which commands ran with real results — never claim a check you did not run.

# Stop and report instead of guessing when
- the issue contradicts the current product specification,
- a product decision is ambiguous or changes user-visible semantics beyond the issue,
- credentials, signing keys or external accounts are required.

# Output
Reply with JSON: branch, prUrl, worktree (absolute path of this worktree), summary (what changed and why), blockers (string, empty when none).`;
}

// ---------------------------------------------------------------------------
// factory-issue
// ---------------------------------------------------------------------------

const IssueTask = Schema.Struct({
  issueUrl: Schema.String,
  key: Schema.String,
  attempt: Schema.Number,
});

const Implemented = Schema.Struct({
  branch: Schema.String,
  prUrl: Schema.String,
  worktree: Schema.String,
  summary: Schema.String,
  blockers: Schema.String,
});

// The issue lifecycle body. Version 4 is the current registration; v1–v3 are
// retired because every run started under them had ended, which is what the
// versioning rule requires before a version may be dropped.
function factoryIssueBody(task: { issueUrl: string; key: string; attempt: number }) {
  return Effect.fn(function* () {
    const { key, attempt } = task;
    let n = 0;
    const named = (prefix: string) => `${prefix}-${++n}`;
    const setLedger = (patch: (cur: Ledger) => Ledger) =>
      step(named("ledger"), { returns: Schema.Void }, patchLedger(key, attempt, patch));
    // One increment per agent turn, journaled like any other step: a replay
    // returns the recorded value instead of counting the turn twice.
    const countAgent = () =>
      setLedger((l) => ({ ...l, agents: (l.agents ?? 0) + 1 }));
    const countHuman = () =>
      setLedger((l) => ({ ...l, humanInterventions: (l.humanInterventions ?? 0) + 1 }));

    const detail: any = yield* step(
      "read-issue",
      { returns: Schema.Unknown },
      issues.read({ project: PROJECT, url: task.issueUrl }),
    );
    const body = String(detail.body ?? "");
    yield* title(`${detail.displayKey ?? `#${key}`} ${detail.title}`);
    yield* tags(["factory", `issue/${key}`]);
    yield* subject(task.issueUrl);
    yield* setLedger((l) => ({
      ...l,
      startedAt: l.startedAt ?? now(),
      issueCreatedAt: l.issueCreatedAt ?? (detail.createdAt ? String(detail.createdAt) : null),
      status: "running",
    }));

    // ---- dependencies -----------------------------------------------------
    const unmet: string[] = [];
    for (const dep of dependencyKeys(body)) {
      const depDetail: any = yield* step(
        named(`dep-${dep}`),
        { returns: Schema.Unknown },
        issues.read({ project: PROJECT, url: issueUrl(dep) }),
      );
      if (depDetail?.state?.category !== "closed") unmet.push(dep);
    }
    if (unmet.length > 0) {
      yield* step(named("block-comment"), { returns: Schema.Void }, issues.comment(
        detail,
        `Agent Factory: waiting on ${unmet.map((d) => `#${d}`).join(", ")}. ` +
          `This issue stays \`agent-blocked\`; the factory retries on its own when dependencies close.`,
      ));
      yield* step(named("block-label"), { returns: Schema.Void }, gh(
        "issue", "edit", task.issueUrl, "--add-label", "agent-blocked", "--remove-label", "agent-ready", "--remove-label", "agent-running",
      ));
      yield* setLedger((l) => ({ ...l, status: "blocked", endedAt: now() }));
      return yield* stop(`blocked on ${unmet.join(",")}`);
    }

    // ---- implement --------------------------------------------------------
    const impl = yield* within(
      "dev",
      { limit: DEV_LIMIT },
      agent.try("implement", {
        project: PROJECT,
        model: MODEL,
        runtimeMode: RUNTIME,
        workspace: { type: "worktree", baseRef: BASE_REF, startFromOrigin: true },
        title: `${detail.displayKey ?? `#${key}`} implement`,
        timeout: "2 hours",
        brief: implementBrief(detail, body, key),
        returns: Implemented,
      }),
    );
    yield* countAgent();
    if (impl.outcome === "failed") {
      yield* step(named("fail-comment"), { returns: Schema.Void }, issues.comment(
        detail,
        `Agent Factory: the implementation turn failed.\n\n\`\`\`\n${String(impl.reason).slice(0, 3000)}\n\`\`\``,
      ));
      yield* step(named("fail-label"), { returns: Schema.Void }, gh(
        "issue", "edit", task.issueUrl, "--add-label", "needs-human", "--remove-label", "agent-running",
      ));
      yield* setLedger((l) => ({ ...l, status: "implementation-failed", endedAt: now() }));
      return yield* stop(`implementation failed: ${impl.reason}`);
    }
    const done = impl.value;
    if (!/^https:\/\/github\.com\/[^/]+\/[^/]+\/pull\/\d+/.test(done.prUrl ?? "")) {
      yield* step(named("nopr-comment"), { returns: Schema.Void }, issues.comment(
        detail,
        `Agent Factory: the agent finished without a pull request.\n\n${done.summary}\n\nBlockers: ${done.blockers || "none stated"}`,
      ));
      yield* step(named("nopr-label"), { returns: Schema.Void }, gh(
        "issue", "edit", task.issueUrl, "--add-label", "needs-human", "--remove-label", "agent-running",
      ));
      yield* setLedger((l) => ({ ...l, status: "no-pr", endedAt: now() }));
      return yield* stop("no pull request");
    }

    const pr: any = { project: PROJECT, url: done.prUrl };
    yield* setLedger((l) => ({
      ...l, implementedAt: now(), prUrl: done.prUrl, prOpenedAt: now(), status: "verifying",
    }));
    yield* step(named("working-label"), { returns: Schema.Void }, gh(
      "issue", "edit", task.issueUrl, "--add-label", "agent-running", "--remove-label", "agent-ready",
    ));

    // ---- local verification (one full Flutter suite at a time) -----------
    let repairs = 0;
    let verifyTotal = 0;
    let verified: any = yield* within("local-flutter", { limit: 1 }, step("verify", { returns: Schema.Unknown }, verify(done.worktree)));
    verifyTotal += Number(verified?.seconds ?? 0);

    while (!verified?.ok && repairs < 2) {
      repairs++;
      const fix = yield* agent.try(named("fix-local"), {
        thread: impl.thread,
        timeout: "1 hour",
        brief: `Local verification of this branch failed. Fix only what is needed for the issue, keep every existing test, then reply with a short summary of the change.\n\n${String(verified?.log).slice(-12000)}`,
      });
      yield* countAgent();
      if (fix.outcome === "failed") break;
      verified = yield* within("local-flutter", { limit: 1 }, step(named("verify-again"), { returns: Schema.Unknown }, verify(done.worktree)));
      verifyTotal += Number(verified?.seconds ?? 0);
    }
    yield* setLedger((l) => ({
      ...l,
      verifiedAt: now(),
      verifySeconds: verifyTotal,
      repairs: l.repairs + repairs,
      status: verified?.ok ? "verified" : "verify-failed",
    }));
    if (!verified?.ok) {
      yield* step(named("verify-comment"), { returns: Schema.Void }, issues.comment(
        detail,
        `Agent Factory: local verification still fails after ${repairs} repair round(s); leaving it to a human.\n\n\`\`\`\n${String(verified?.log).slice(-8000)}\n\`\`\``,
      ));
      yield* step(named("verify-label"), { returns: Schema.Void }, gh("issue", "edit", task.issueUrl, "--add-label", "needs-human"));
      yield* setLedger((l) => ({ ...l, status: "local-verification-failed", endedAt: now() }));
      return yield* stop("local verification failed");
    }

    // ---- CI: wait, repair, wait ------------------------------------------
    let ciRepairs = 0;
    let standing: any = yield* pullRequests.wait("ci-1", pr, { until: "checks", timeout: "90 minutes" });
    while (
      Option.isSome(standing) &&
      standing.value.state === "open" &&
      standing.value.checks === "failing" &&
      ciRepairs < 2
    ) {
      ciRepairs++;
      const logs = yield* step(named("ci-logs"), { returns: Schema.String }, failingLogs(pr));
      const fix = yield* agent.try(named("fix-ci"), {
        thread: impl.thread,
        timeout: "1 hour",
        brief: `CI on ${pr.url} failed. Read the log, fix the cause without weakening tests, push to the same branch, and reply with what changed.\n\n\`\`\`\n${logs.slice(-14000)}\n\`\`\``,
      });
      yield* countAgent();
      if (fix.outcome === "failed") break;
      standing = yield* pullRequests.wait(named("ci-again"), pr, { until: "checks", timeout: "90 minutes" });
    }
    yield* setLedger((l) => ({
      ...l, repairs: l.repairs + ciRepairs, status: "ci-wait-done",
    }));

    if (Option.isNone(standing)) {
      yield* step(named("ci-timeout"), { returns: Schema.Void }, issues.comment(detail, "Agent Factory: CI did not settle within the wait window; leaving the PR to a human."));
      yield* step(named("ci-timeout-label"), { returns: Schema.Void }, gh("issue", "edit", task.issueUrl, "--add-label", "needs-human"));
      yield* setLedger((l) => ({ ...l, status: "ci-timeout", endedAt: now() }));
      return yield* stop("ci timeout");
    }
    const st: any = standing.value;
    if (st.state !== "open") {
      yield* setLedger((l) => ({ ...l, status: st.state, endedAt: now() }));
      return yield* stop(`pr ${st.state}`);
    }
    if (st.checks !== "passing") {
      yield* step(named("ci-red-comment"), { returns: Schema.Void }, issues.comment(
        detail,
        `Agent Factory: CI is **${st.checks}** on ${pr.url} after ${ciRepairs} repair round(s); a human needs to look.`,
      ));
      yield* step(named("ci-red-label"), { returns: Schema.Void }, gh("issue", "edit", task.issueUrl, "--add-label", "needs-human"));
      yield* setLedger((l) => ({ ...l, status: `checks-${st.checks}`, endedAt: now() }));
      return yield* stop(`checks ${st.checks}`);
    }

    yield* setLedger((l) => ({ ...l, ciGreenAt: now(), status: "in-review" }));
    yield* step(named("review-label"), { returns: Schema.Void }, gh(
      "issue", "edit", task.issueUrl, "--add-label", "agent-review", "--remove-label", "agent-running",
    ));
    yield* step(named("review-comment"), { returns: Schema.Void }, issues.comment(
      detail,
      `Agent Factory: ${pr.url} is green (CI passing, local verification passing). It is ready for human review; the factory will not merge it.\n\n${done.summary}`,
    ));

    // ---- review loop: repair requested changes, stop on merge/close ------
    // The body replays after every wait, so "now" is read once, in a step, and
    // advanced only after a round of feedback has been handled. A clock read
    // directly in the body would be recomputed on replay and hide feedback.
    let reviewedAt = yield* step("review-since", { returns: Schema.String }, Effect.sync(() => now()));
    for (let cycle = 0; cycle < 5; cycle++) {
      yield* pullRequests.wait(named("review-wait"), pr, { until: "merged", timeout: "15 minutes" });
      const read: any = yield* step(named("review-read"), { returns: Schema.Unknown }, pullRequests.read(pr));
      if (read?.state === "merged") {
        yield* setLedger((l) => ({ ...l, status: "merged", endedAt: now() }));
        yield* step(named("merged-label"), { returns: Schema.Void }, gh(
          "issue", "edit", task.issueUrl, "--add-label", "done", "--remove-label", "agent-review",
        ));
        return { outcome: "merged" as const, prUrl: pr.url };
      }
      if (read?.state === "closed") {
        yield* setLedger((l) => ({ ...l, status: "closed", endedAt: now() }));
        return yield* stop("pr closed without merge");
      }

      const feedback = yield* step(
        named("review-feedback"),
        { returns: Schema.Struct({ text: Schema.String, fresh: Schema.Boolean }) },
        freshFeedback(pr, reviewedAt),
      );
      if (!feedback.fresh) continue;
      yield* countHuman();
      reviewedAt = yield* step(named("review-advanced"), { returns: Schema.String }, Effect.sync(() => now()));

      const fix = yield* agent.try(named("fix-review"), {
        thread: impl.thread,
        timeout: "1 hour",
        brief: `Review feedback arrived on ${pr.url}. Address it on the same branch (no force-push, no test weakening, no product decisions on your own — ask in a comment if a decision is truly needed), then reply with what changed.\n\n${feedback.text.slice(0, 14000)}`,
      });
      yield* countAgent();
      if (fix.outcome === "failed") continue;

      const again: any = yield* within("local-flutter", { limit: 1 }, step(named("review-verify"), { returns: Schema.Unknown }, verify(done.worktree)));
      yield* setLedger((l) => ({
        ...l, repairs: l.repairs + 1, verifySeconds: l.verifySeconds + Number(again?.seconds ?? 0),
      }));

      const rewait: any = yield* pullRequests.wait(named("review-ci"), pr, { until: "checks", timeout: "90 minutes" });
      const reread: any = yield* step(named("review-reread"), { returns: Schema.Unknown }, pullRequests.read(pr));
      if (reread?.state === "merged") {
        yield* setLedger((l) => ({ ...l, status: "merged", endedAt: now() }));
        yield* step(named("merged-label-2"), { returns: Schema.Void }, gh(
          "issue", "edit", task.issueUrl, "--add-label", "done", "--remove-label", "agent-review",
        ));
        return { outcome: "merged" as const, prUrl: pr.url };
      }
      if (Option.isSome(rewait) && (rewait.value as any).checks === "failing") {
        const logs = yield* step(named("review-ci-logs"), { returns: Schema.String }, failingLogs(pr));
        yield* agent.try(named("review-ci-fix"), {
          thread: impl.thread,
          timeout: "1 hour",
          brief: `CI failed again on ${pr.url} after the review fix. Fix the cause and push.\n\n\`\`\`\n${logs.slice(-12000)}\n\`\`\``,
        });
        yield* countAgent();
      }
    }

    yield* step(named("review-linger"), { returns: Schema.Void }, issues.comment(
      detail,
      `Agent Factory: ${pr.url} is still open with no merge after the review window; handing it back to a human.`,
    ));
    yield* setLedger((l) => ({ ...l, status: "awaiting-human", endedAt: now() }));
    return { outcome: "awaiting-human" as const, prUrl: pr.url };
  })();
}

// One registration. v1 (which read the review clock in the body) and v2 are
// retired: every run started under them has ended, which is what the workflow
// versioning rule requires before a version may be dropped. v3 renames the
// in-progress label to `agent-running`; v4 is the same body with that rename,
// because a registered version's body must not change under a live run.
const factoryIssueV4 = workflow(
  "factory-issue",
  { version: 4, payload: IssueTask },
  Effect.fn(function* (task) { return yield* factoryIssueBody(task); }),
);

function failingLogs(pr: any) {
  return Effect.gen(function* () {
    const checksJson = yield* gh("pr", "checks", pr.url, "--json", "name,state,link");
    let checks: any[] = [];
    try { checks = JSON.parse(checksJson); } catch { checks = []; }
    const failing = checks.filter((c) => /fail/i.test(String(c.state)));
    const lines: string[] = [];
    for (const c of failing.slice(0, 3)) {
      const m = /\/actions\/runs\/(\d+)\/job\/(\d+)/.exec(String(c.link ?? ""));
      if (!m) continue;
      try {
        const out = yield* sh("gh", ["run", "view", m[1], "--job", m[2], "--log-failed"], PROJECT);
        lines.push(`## ${c.name} (run ${m[1]} job ${m[2]})\n${out.slice(-7000)}`);
      } catch (e: any) {
        lines.push(`## ${c.name}: could not read log: ${String(e?.message ?? e).slice(0, 500)}`);
      }
    }
    return lines.length ? lines.join("\n\n") : "No failing check logs were available; inspect the PR checks page.";
  });
}

function freshFeedback(pr: any, sinceIso: string) {
  return Effect.gen(function* () {
    const since = Date.parse(sinceIso);
    const json = yield* gh("pr", "view", pr.url, "--json", "reviews,comments");
    let data: any = {};
    try { data = JSON.parse(json); } catch { data = {}; }
    const items: { at: number; text: string }[] = [];
    for (const r of data.reviews ?? []) {
      const at = Date.parse(r.submittedAt ?? r.createdAt ?? "");
      if (!Number.isFinite(at) || at <= since) continue;
      if (String(r.state).toUpperCase() === "PENDING") continue;
      items.push({ at, text: `REVIEW ${r.state} by ${r.author?.login}: ${r.body ?? ""}` });
    }
    for (const c of data.comments ?? []) {
      const at = Date.parse(c.createdAt ?? "");
      if (!Number.isFinite(at) || at <= since) continue;
      items.push({ at, text: `COMMENT by ${c.author?.login}: ${c.body ?? ""}` });
    }
    items.sort((a, b) => a.at - b.at);
    return { text: items.map((i) => i.text).join("\n\n"), fresh: items.length > 0 };
  });
}

// ---------------------------------------------------------------------------
// factory-dispatch
// ---------------------------------------------------------------------------

const LIVE_RUN_STATUS = ["running", "waiting", "paused"];

// A claim that dies without touching the issue must not be retried forever.
const MAX_ATTEMPTS = Number(process.env.FACTORY_MAX_ATTEMPTS ?? 3);

// Statuses that mean the attempt ended on purpose; dispatch must not requeue
// them as if the run had been interrupted.
const ENDED_STATUS = [
  "blocked", "implementation-failed", "no-pr", "local-verification-failed",
  "verify-failed", "ci-timeout", "closed", "merged", "awaiting-human", "in-review",
];

// Most recent ledger row for an issue key, or null.
function lastAttempt(key: string) {
  return Effect.gen(function* () {
    const rows = yield* store.entries(`factory/ledger/${key}/`, Ledger);
    if (rows.length === 0) return null;
    return rows
      .map((r: { value: Ledger }) => r.value)
      .sort((a: Ledger, b: Ledger) => b.attempt - a.attempt)[0];
  });
}

workflow(
  "factory-dispatch",
  { version: 3, payload: Tick, triggers: [every(POLL)], concurrency: 1 },
  Effect.fn(function* (tick) {
    yield* title(`factory dispatch ${tick.scheduledAt.slice(11, 16)}`);
    yield* tags(["factory", "dispatch"]);

    // ---- recovery: agent-running issues whose run is gone -----------------
    const activeList: any[] = yield* step(
      "list-working",
      { returns: Schema.Array(Schema.Unknown) },
      issues.list({ project: PROJECT, state: "open", labels: ["agent-running"], limit: 20 }),
    );
    const recovered: string[] = [];
    for (const it of activeList) {
      const key = String(it.key);
      const live = yield* step(
        `recover-${key}`,
        { returns: Schema.Struct({ action: Schema.String }) },
        Effect.gen(function* () {
          const rs = yield* runs({ workflow: "factory-issue", subject: String(it.url) });
          // Anything still running, waiting or paused will finish or resume on
          // its own; a paused run also holds (and releases) its pool places.
          const active = rs.some((r: any) => LIVE_RUN_STATUS.includes(String(r.status)));
          if (active) return { action: "active" };
          const newest = rs[0];
          // Cancelled by a person means stop, not restart. Ask instead.
          if (newest && String(newest.status) === "cancelled") return { action: "cancelled" };
          const last = yield* lastAttempt(key);
          // A run that ended deliberately (blocked, failed, awaiting human) is
          // not orphaned: its labels and ledger already say what happened.
          if (last && ENDED_STATUS.includes(last.status)) return { action: "ended" };
          return { action: "orphaned" };
        }),
      );
      if (live.action === "cancelled") {
        yield* step(`cancelled-${key}`, { returns: Schema.Void }, Effect.gen(function* () {
          yield* Effect.catch(
            gh("issue", "edit", it.url, "--add-label", "needs-human", "--remove-label", "agent-running"),
            () => Effect.succeed(""),
          );
          yield* Effect.catch(
            issues.comment(it, "Agent Factory: this run was cancelled, so it is not restarted automatically. Move it back to `agent-ready` (or a person can take it) to run again."),
            () => Effect.succeed(""),
          );
        }));
      }
      if (live.action === "orphaned") {
        yield* step(`requeue-${key}`, { returns: Schema.Void }, Effect.gen(function* () {
          yield* Effect.catch(
            gh("issue", "edit", it.url, "--add-label", "agent-ready", "--remove-label", "agent-running", "--remove-label", "agent-review"),
            () => Effect.succeed(""),
          );
          yield* Effect.catch(
            issues.comment(it, "Agent Factory: the previous run ended without finishing (server restart or interruption). Requeued for a fresh attempt."),
            () => Effect.succeed(""),
          );
        }));
        recovered.push(String(it.displayKey ?? key));
      }
    }

    // ---- claims: agent-ready, plus agent-blocked whose deps may have closed
    const candidates: any[] = [];
    for (const label of ["agent-ready", "agent-blocked"]) {
      const list: any[] = yield* step(
        `list-${label}`,
        { returns: Schema.Array(Schema.Unknown) },
        issues.list({ project: PROJECT, state: "open", labels: [label], limit: 20 }),
      );
      for (const it of list) candidates.push({ ...it, __label: label });
    }

    const claimed: string[] = [];
    for (const it of candidates) {
      const key = String(it.key);
      const outcome = yield* step(
        `claim-${key}`,
        { returns: Schema.Struct({ started: Schema.Boolean, reason: Schema.String }) },
        Effect.gen(function* () {
          let fresh: any;
          try {
            fresh = yield* issues.read({ project: PROJECT, url: it.url });
          } catch (e: any) {
            return { started: false, reason: `read failed: ${String(e?.message ?? e).slice(0, 300)}` };
          }
          const labels = labelNames(fresh);
          if (!labels.includes("agent-ready") && !labels.includes("agent-blocked")) {
            return { started: false, reason: "no longer queued" };
          }
          if (labels.includes("needs-human")) return { started: false, reason: "needs-human" };

          // A requeued attempt whose last PR is still open must not open a
          // second PR. Hold it for a person instead of rebuilding the work.
          const last = yield* lastAttempt(key);
          if (last?.prUrl) {
            let prState = "";
            try {
              const viewed = yield* sh("gh", ["pr", "view", String(last.prUrl), "--json", "state"]);
              prState = String(JSON.parse(viewed)?.state ?? "").toLowerCase();
            } catch {
              prState = "unknown";
            }
            if (prState === "open") {
              yield* Effect.catch(
                gh("issue", "edit", it.url, "--add-label", "needs-human", "--remove-label", "agent-ready", "--remove-label", "agent-blocked"),
                () => Effect.succeed(""),
              );
              yield* Effect.catch(
                issues.comment(it, `Agent Factory: ${last.prUrl} is still open, so this Issue is held rather than rebuilt (a new attempt would open a duplicate PR). Merge or close that PR, or reopen the Issue deliberately.`),
                () => Effect.succeed(""),
              );
              return { started: false, reason: `open PR ${last.prUrl}` };
            }
          }

          const body = String(fresh.body ?? "");
          for (const dep of dependencyKeys(body)) {
            const depDetail: any = yield* issues.read({ project: PROJECT, url: issueUrl(dep) });
            if (depDetail?.state?.category !== "closed") {
              if (!labels.includes("agent-blocked")) {
                yield* Effect.catch(
                  gh("issue", "edit", it.url, "--add-label", "agent-blocked", "--remove-label", "agent-ready"),
                  () => Effect.succeed(""),
                );
              }
              return { started: false, reason: `depends on #${dep}` };
            }
          }

          const attemptEntry = store.entry(`factory/attempt/${key}`, Schema.Number);
          const next = yield* attemptEntry.update((cur) => (Option.isSome(cur) ? cur.value + 1 : 1));
          const attemptNo = Option.isSome(next) ? next.value : 1;
          if (attemptNo > MAX_ATTEMPTS) {
            // Bounded retries: hand it to a person rather than looping.
            yield* Effect.catch(
              gh("issue", "edit", it.url, "--add-label", "needs-human", "--remove-label", "agent-ready", "--remove-label", "agent-blocked"),
              () => Effect.succeed(""),
            );
            yield* Effect.catch(
              issues.comment(it, `Agent Factory: gave up after ${MAX_ATTEMPTS} attempts. A person needs to look at the last run's comments.`),
              () => Effect.succeed(""),
            );
            return { started: false, reason: "attempt cap reached" };
          }

          yield* Effect.catch(
            gh("issue", "edit", it.url, "--add-label", "agent-running", "--remove-label", "agent-ready", "--remove-label", "agent-blocked"),
            () => Effect.succeed(""),
          );
          yield* store.entry(ledgerKey(key, attemptNo), Ledger).set(
            emptyLedger(key, attemptNo, String(it.url), String(fresh.title ?? key)),
          );
          const startedRun = yield* start(
            factoryIssueV4,
            { issueUrl: String(it.url), key, attempt: attemptNo },
            { key: `issue/${key}/${attemptNo}` },
          );
          return { started: true, reason: String(startedRun.runId) };
        }),
      );
      if (outcome.started) claimed.push(`${it.displayKey ?? key}: ${outcome.reason}`);
    }

    return { recovered, queued: candidates.length, claimed };
  }),
);

// ---------------------------------------------------------------------------
// factory-selftest — proves the pure parsing helpers without touching GitHub.
// Manual only; install.sh runs it as part of its smoke test.
// ---------------------------------------------------------------------------

workflow(
  "factory-selftest",
  { version: 1, payload: Tick, returns: Schema.Struct({ passed: Schema.Number, failed: Schema.Array(Schema.String) }) },
  Effect.fn(function* () {
    yield* title("factory selftest");
    const result = yield* step(
      "assert",
      { returns: Schema.Struct({ passed: Schema.Number, failed: Schema.Array(Schema.String) }) },
      Effect.sync(() => {
        const failed: string[] = [];
        let passed = 0;
        const eq = (name: string, actual: unknown, expected: unknown) => {
          if (JSON.stringify(actual) === JSON.stringify(expected)) passed++;
          else failed.push(`${name}: got ${JSON.stringify(actual)}, want ${JSON.stringify(expected)}`);
        };

        eq("depends on", dependencyKeys("Depends on #12"), ["12"]);
        eq("blocked by + prose", dependencyKeys("Blocked by #7 and #8.\nUnrelated #99"), ["7", "8"]);
        eq("chinese", dependencyKeys("依赖 #31"), ["31"]);
        eq("none", dependencyKeys("Closes #5 but not a dependency"), []);
        eq("next line not included", dependencyKeys("Blocked by #7\nAddress #8 later"), ["7"]);
        eq("dedupe", dependencyKeys("Depends on #4\nBlocked by #4"), ["4"]);

        const body = [
          "Intro text",
          "## Scope",
          "Only tool/foo.sh",
          "## Acceptance criteria",
          "1. it works",
          "2. it does not break x",
          "## Out of scope",
          "Version bumps",
        ].join("\n");
        eq("section scope", section(body, ["Scope"]), "Only tool/foo.sh");
        eq("section acceptance", section(body, ["Acceptance", "Acceptance criteria"]), "1. it works\n2. it does not break x");
        eq("section missing", section(body, ["Nope"]), "");
        eq("section chinese", section("## 验收\n- a\n## 范围\n- b", ["验收"]), "- a");

        eq("labels object", labelNames({ labels: [{ name: "a" }, "b"] }), ["a", "b"]);
        eq("labels missing", labelNames({}), []);

        const ledger = emptyLedger("9", 1, "https://x/9", "t");
        eq("ledger starts queued", [ledger.status, ledger.repairs, ledger.prUrl], ["queued", 0, null]);
        eq("ledger counters start at zero", [ledger.agents, ledger.humanInterventions, ledger.issueCreatedAt], [0, 0, null]);

        return { passed, failed };
      }),
    );
    if (result.failed.length > 0) {
      // A failing selftest must be loud, not a quiet return value.
      return yield* stop(`selftest failed:\n${result.failed.join("\n")}`);
    }
    return result;
  }),
);

// ---------------------------------------------------------------------------
// factory-stats
// ---------------------------------------------------------------------------

const Stats = Schema.Struct({
  generatedAt: Schema.String,
  total: Schema.Number,
  byStatus: Schema.Record(Schema.String, Schema.Number),
  merged: Schema.Number,
  awaitingHuman: Schema.Number,
  avgRepairs: Schema.Number,
  avgVerifySeconds: Schema.Number,
  avgCiSeconds: Schema.Number,
  avgWallSeconds: Schema.Number,
  avgAgents: Schema.Number,
  avgHumanInterventions: Schema.Number,
  avgQueueSeconds: Schema.Number,
  lines: Schema.Array(Schema.String),
});

workflow(
  "factory-stats",
  { version: 2, payload: Tick, triggers: [daily("09:00")] },
  Effect.fn(function* () {
    yield* title("factory stats");
    yield* tags(["factory", "stats"]);
    const summary = yield* step(
      "summarize",
      { returns: Stats },
      Effect.gen(function* () {
        const rows = yield* store.entries("factory/ledger/", Ledger);
        const byStatus: Record<string, number> = {};
        let repairs = 0, verify = 0, ci = 0, wall = 0, merged = 0, awaiting = 0, timed = 0;
        let agents = 0, human = 0, queue = 0, queued = 0;
        for (const { value: l } of rows) {
          byStatus[l.status] = (byStatus[l.status] ?? 0) + 1;
          repairs += l.repairs;
          verify += l.verifySeconds;
          agents += l.agents ?? 0;
          human += l.humanInterventions ?? 0;
          // Queue time is filing -> first agent turn. Rows written before
          // issueCreatedAt existed fall back to the claim time (lower bound).
          if (l.startedAt) {
            const from = Date.parse(l.issueCreatedAt ?? l.queuedAt);
            if (Number.isFinite(from)) {
              queue += Math.max(0, (Date.parse(l.startedAt) - from) / 1000);
              queued++;
            }
          }
          // ciSeconds is only filled when the run reached the CI phase; for a
          // run that passed CI, verifiedAt -> ciGreenAt is the real wait, and
          // that is what a live run of this version records. Prefer it.
          ci += l.ciSeconds > 0
            ? l.ciSeconds
            : (l.verifiedAt && l.ciGreenAt ? Math.max(0, (Date.parse(l.ciGreenAt) - Date.parse(l.verifiedAt)) / 1000) : 0);
          if (l.status === "merged") merged++;
          if (l.status === "awaiting-human" || l.status === "in-review") awaiting++;
          if (l.startedAt && l.endedAt) {
            wall += (Date.parse(l.endedAt) - Date.parse(l.startedAt)) / 1000;
            timed++;
          }
        }
        const n = rows.length || 1;
        const fmt = (s: number) => `${Math.round(s / 60)}m`;
        return {
          generatedAt: now(),
          total: rows.length,
          byStatus,
          merged,
          awaitingHuman: awaiting,
          avgRepairs: Math.round((repairs / n) * 10) / 10,
          avgVerifySeconds: Math.round(verify / n),
          avgCiSeconds: Math.round(ci / n),
          avgWallSeconds: timed ? Math.round(wall / timed) : 0,
          avgAgents: Math.round((agents / n) * 10) / 10,
          avgHumanInterventions: Math.round((human / n) * 10) / 10,
          avgQueueSeconds: queued ? Math.round(queue / queued) : 0,
          lines: [
            `Factory ledger — ${rows.length} issue attempt(s)`,
            ...Object.entries(byStatus).sort((a, b) => b[1] - a[1]).map(([k, v]) => `- ${k}: ${v}`),
            `- merged: ${merged}; awaiting human: ${awaiting}`,
            `- avg queue: ${fmt(queued ? queue / queued : 0)}; avg issue wall time: ${fmt(timed ? wall / timed : 0)}`,
            `- avg agent turns/attempt: ${Math.round((agents / n) * 10) / 10}; avg human interventions/attempt: ${Math.round((human / n) * 10) / 10}`,
            `- avg repairs/attempt: ${Math.round((repairs / n) * 10) / 10}`,
            `- avg local verification: ${fmt(verify / n)}; avg CI wait: ${fmt(ci / n)}`,
          ],
        };
      }),
    );

    if (LEDGER_ISSUE) {
      yield* step(
        "post",
        { returns: Schema.Void },
        issues.comment(
          { project: PROJECT, url: issueUrl(LEDGER_ISSUE) } as any,
          `${summary.lines.join("\n")}\n\n_Valid product delivery is the metric; code volume and agent count are not._`,
        ),
      );
    }
    return summary;
  }),
);
