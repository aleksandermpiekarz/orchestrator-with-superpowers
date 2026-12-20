# Model Orchestrator and Test-After Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace TDD with a test-after skill and add a configurable role → level → model orchestrator used by every skill that dispatches subagents.

**Architecture:** A new `orchestrating-models` skill owns roles, levels, the coding-level question, and escalation; a zero-dependency bash script resolves layered `key = value` config. A new `testing-after-implementation` skill replaces `test-driven-development`. Existing skills point at both.

**Tech Stack:** Markdown skills, bash.

**Spec:** `docs/superpowers/specs/2026-12-20-model-orchestrator-and-test-after-design.md`

## Global Constraints

- Zero dependencies: bash + coreutils only for the config script (no jq, no node).
- Every `skills/*/SKILL.md` stays under 20,000 bytes (`tests/skill-size`).
- Default mapping: `level.1 = haiku`, `level.2 = sonnet`, `level.3 = opus`.
- Default roles: explorer 1, tech-lead 3, implementer ask, test-writer = implementer, reviewer 2, final-reviewer 3; `ask.coding = per-plan`.
- Config layers in order: bundled → `${XDG_CONFIG_HOME:-$HOME/.config}/superpowers/models.conf` → `<repo-root>/.superpowers-models.conf` → `$SUPERPOWERS_MODELS_CONF`.
- No remaining reference to `superpowers:test-driven-development` anywhere in shipped files.

## Review Focus

- Config line with spaces/tabs around `=`, comments, blank lines, CRLF → parsed.
- Unknown role or level not defined → exit 2, clear message, no silent default.
- `implementer = ask` resolved without a level → exit 3, not a model name.
- Running outside a git repo → project layer skipped, no error.
- `test-writer` unset in a user layer → still follows the implementer.

---

### Task 1: models config script

**Complexity:** 2 — new script with layered parsing and error codes.

**Files:**
- Create: `skills/orchestrating-models/models.conf`, `skills/orchestrating-models/scripts/models`
- Test: `tests/orchestrating-models/test-models-script.sh`

- [ ] Implement `models show|level ROLE|model ROLE [LEVEL]|model-for-level N` per spec.
- [ ] Write tests covering defaults, each layer overriding, Review Focus inputs.
- [ ] Prove the tests can fail: break the override order, see a test fail, restore.
- [ ] Run: `bash tests/orchestrating-models/test-models-script.sh` → `PASS`.
- [ ] Commit.

### Task 2: orchestrating-models skill

**Complexity:** 2 — behavior-shaping prose.

**Files:** Create `skills/orchestrating-models/SKILL.md`.

- [ ] Roles table, levels, the coding-level question (exact wording from spec), recommendation heuristic, escalation and failure triage, credit to midego1/claude-orchestrate (MIT).
- [ ] Commit.

### Task 3: testing-after-implementation skill (replaces TDD)

**Complexity:** 2.

**Files:** Create `skills/testing-after-implementation/SKILL.md`; move `writing-good-tests.md` there and adapt; delete `skills/test-driven-development/`.

- [ ] Commit.

### Task 4: integrate skills

**Complexity:** 3 — touches every workflow skill.

**Files:** `using-superpowers`, `brainstorming`, `writing-plans`, `subagent-driven-development` (SKILL.md, prompts, references), `executing-plans`, `requesting-code-review`, `dispatching-parallel-agents`, `systematic-debugging`, `verification-before-completion`, `writing-skills` (+ references), `using-superpowers/references/*-tools.md`.

- [ ] Replace TDD references; route model choices through `orchestrating-models`.
- [ ] Commit.

### Task 5: manifests, README, tests

**Complexity:** 1.

- [ ] Update plugin descriptions/keywords, `.muse-plugin/plugin.json` skill list, README skill list, hermes bootstrap test.
- [ ] Run: every `tests/*/test-*.sh` that runs offline → PASS.
- [ ] Commit.
