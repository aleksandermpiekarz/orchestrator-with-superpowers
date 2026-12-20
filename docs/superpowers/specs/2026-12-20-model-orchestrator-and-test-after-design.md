# Model orchestrator and test-after testing — design

Fork-specific change for `aleksandermpiekarz/orchestrator-with-superpowers`.
Not intended for upstream obra/superpowers (AGENTS.md: fork-specific changes
are not accepted there).

## What the human partner asked for

1. Replace test-driven development with a skill that writes tests **after**
   the code is implemented.
2. Give the plugin an orchestrator with role-based model selection:
   one model for browsing files, another for planning and review, another
   for coding depending on how hard the problem is (haiku → sonnet).
3. Planning must know it is a tech-lead job on a stronger model. Coding
   asks the human partner for a level — 1 = haiku, 2 = sonnet,
   3 = opus — and says what it recommends.
4. Which model backs each level must be configurable.

## Research (2026-12-20)

- **Test-after skill:** no published skill does "implement, then write the
  tests" found. The closest public skills are mutation-testing skills
  (e.g. secondsky/claude-skills `mutation-testing`, Lullabot "Improve Test
  Quality") that check existing tests by injecting faults. We write our own
  skill, `testing-after-implementation`, and borrow the one idea that keeps
  test-after honest: **a test must be seen failing against a deliberately
  broken implementation** (a manual mutation check). The existing
  `writing-good-tests.md` reference moves into the new skill.
- **Orchestrator (revised):** the base is `wshobson/agents` (MIT, ~44k
  stars, a Claude Code plugin in the same shape as Superpowers), chosen by
  your human partner over a small first pick. Taken: real subagent
  definitions with a `model:` alias per agent (`haiku`/`sonnet`/`opus`,
  `inherit` = chosen at runtime), its model selection criteria, the
  planning → execution pattern (strong model plans, cheaper builds, separate
  review), the agent-type selection matrix, file-ownership rules for
  parallel implementers, Verified / Not verified reporting, and the harness
  model mapping (as config examples). The role agents in `agents/` are
  adapted from its agent-teams plugin. Not taken: its ~200 domain agents,
  Python adapter tooling, Agent Teams lifecycle (experimental, Claude-only).
  Frontmatter models are static, so they are only a fallback: the
  orchestrator still passes the configured model explicitly.
  Kept from the first pick, `midego1/claude-orchestrate` (MIT): failure
  triage where only capability failures escalate, and a per-task dispatch
  cap. Rejected: `ruvnet/ruflo` (npm runtime, breaks zero-dependency),
  `oh-my-openagent` (Sustainable Use License), Roo Code (archived),
  `Zihao-Wu06/claude-code-orchestrate` (CC BY-NC),
  `jdogresorg/claude-model-router` (rewrites `~/.claude/CLAUDE.md`).

## Design

### Roles and levels

Levels are capability tiers: `1`, `2`, `3`. Each level maps to a model
name the harness understands (default `haiku`, `sonnet`, `opus`).

| Role | Does | Default level |
|------|------|---------------|
| `explorer` | read-only: find files, map code, answer "where/how does X work" | 1 |
| `tech-lead` | writes design docs and implementation plans, rules on plan conflicts | 3 |
| `implementer` | writes the code for a plan task | **ask** |
| `test-writer` | writes tests after implementation (same seat as implementer unless split) | same as implementer |
| `reviewer` | per-task spec + quality review | 2 |
| `final-reviewer` | whole-branch review before merge | 3 |

`implementer = ask` means: before the first implementation dispatch of a
plan, ask the human partner for a coding level, with a recommendation.

### Configuration

Plain `key = value` file, parsed by a bash script (zero dependencies).
Layers, later overrides earlier:

1. bundled defaults `skills/orchestrating-models/models.conf`
2. user: `${XDG_CONFIG_HOME:-~/.config}/superpowers/models.conf`
3. project: `<repo-root>/.superpowers-models.conf`
4. `SUPERPOWERS_MODELS_CONF=<file>` (one extra file, highest)

Keys: `level.<N> = <model>`, `role.<role> = <N>|ask`,
`ask.coding = per-plan|per-task|never`.

Script: `skills/orchestrating-models/scripts/models`
- `models show` — prints the resolved table and which files contributed.
- `models level ROLE` — prints the role's level or `ask`.
- `models model ROLE [LEVEL]` — prints the model for a role; with an
  explicit LEVEL (the human partner's answer) uses that; `ask` without a
  LEVEL exits 3 so the caller knows it must ask.
- `models model-for-level N` — prints the model for level N.
- Unknown role / level / malformed line → exit 2 with a message.

### Asking for the coding level

Before the first implementer dispatch (SDD) or the first task (inline
execution) — not per task, unless `ask.coding = per-task`:

> Coding level for this plan? 1 = haiku, 2 = sonnet, 3 = opus
> (from your models config). I recommend **2** because <one sentence from
> the plan>. Or **auto**: I pick per task from each task's Complexity line.

The model names in the question come from `models show`, not from memory.
The answer is recorded in the ledger as `Coding level: <N|auto> — <who chose>`.
`ask.coding = never` skips the question and uses the recommendation
(per-task auto). Recommendation heuristic (from SDD's old Model Selection
plus orchestrate's tiers): complete code in the plan or 1–2 files with a
full spec → 1; multi-file integration → 2; design judgment / broad
codebase → 3.

### Escalation

Failure triage before escalating: spec gap → fix the brief; environment →
fix the env; capability → re-dispatch one level up (cap: level 3);
unverifiable → ask for a test hook. Fix-loop rounds 4–5 use implementer
level + 1. At most 3 dispatches per task at the same level.

### Planning is a tech-lead job

`writing-plans` and design docs run at the `tech-lead` level. If the
session model is below that level and a subagent tool exists, the session
dispatches a tech-lead subagent to draft the plan from the approved spec
and then reviews it; otherwise it writes the plan itself. Every plan task
carries `**Complexity:** 1|2|3 — <reason>`, which drives the recommendation
and `auto` mode.

### Test-after workflow (replaces TDD)

Per task: implement → write tests that name the break they catch →
run, green → **prove each test can fail**: break the implementation on
purpose (revert the change, flip a condition, return a wrong value), run,
see it fail for the expected reason, restore, green again → commit.
For bug fixes: reproduce the bug (any way — a script, a manual run),
fix it, write the regression test, revert the fix and watch the test
fail, restore. Plans' step template changes accordingly. Evidence in
reports becomes "GREEN / BROKEN→RED / RESTORED→GREEN".

### Integration points

- `using-superpowers`: one section on role-based dispatch.
- `brainstorming`: deep code reading for "Look Before You Ask" may go to
  an `explorer`; design is tech-lead work.
- `writing-plans`: tech-lead level, Complexity line, test-after steps,
  handoff mentions the coding-level question.
- `subagent-driven-development`: Model Selection replaced by
  orchestrating-models; implementer/reviewer/final-reviewer resolve models
  through the script; prompts use test-after evidence.
- `executing-plans`: test-after per task; final reviewer from config.
- `requesting-code-review`, `dispatching-parallel-agents`,
  `systematic-debugging`, `verification-before-completion`,
  `writing-skills`: references updated.
- Manifests/README: drop "TDD" wording; register the new skills.

## Not doing

- No per-harness agent files with pinned models (would defeat configuration).
- No eval-harness runs (evals/ is not cloned here); verified with the repo's
  shell tests plus new tests for the `models` script.
