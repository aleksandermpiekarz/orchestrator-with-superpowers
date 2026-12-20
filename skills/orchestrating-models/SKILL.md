---
name: orchestrating-models
description: Use before dispatching any subagent — exploring code, planning, implementing, writing tests, or reviewing — to pick its model from the configured role levels, and before the first implementation task of a plan to ask your human partner for the coding level
---

# Orchestrating Models

Every subagent you dispatch sits in a **role**. Every role runs at a
**level**. Every level is a **model** your human partner configured. You
never pick a model from memory or taste: you resolve it.

**Core principle:** cheap seats read, strong seats decide, and your human
partner chooses how much power writes their code.

## Roles

| Role | The seat | Default level |
|------|----------|---------------|
| `explorer` | Read-only: find files, map how code works today, answer "where is X / what calls Y". Never edits. | 1 |
| `tech-lead` | Design docs, implementation plans, plan-conflict rulings, architecture calls. | 3 |
| `implementer` | Writes the code for one plan task, then its tests. | **ask** |
| `test-writer` | Writes tests after implementation when that is dispatched as its own seat. Follows the implementer's level unless configured. | = implementer |
| `reviewer` | Per-task spec + quality review. | 2 |
| `final-reviewer` | Whole-branch review before merge. | 3 |

Levels by default: **1 = haiku, 2 = sonnet, 3 = opus**. Your human partner
may have changed any of this — which is why you always resolve.

## Resolving a model

Run this skill's `bash scripts/models` by its absolute path, from the
working tree you're executing in (it reads the project's config from
there):

- `bash scripts/models show` by its absolute path — the whole resolved
  table and the files it came from. Run it once at the start of any
  plan execution; quote its levels when you ask your human partner.
- `bash scripts/models model ROLE` by its absolute path — the model for
  a role. Exit 3 means the role is `ask`: you must have your human
  partner's level first, then run `bash scripts/models model ROLE LEVEL`
  by its absolute path.
- `bash scripts/models model-for-level N` by its absolute path — for
  escalation (level + 1).

Pass the printed name as the dispatch's model, **explicitly, every
time**. An omitted model inherits your session's model — usually the most
expensive one — and silently defeats the whole configuration.

Without bash, read `models.conf` beside this file and then, if they exist,
`~/.config/superpowers/models.conf` and `<repo-root>/.superpowers-models.conf`;
later files win key by key.

### Where your human partner configures it

```
# ~/.config/superpowers/models.conf      (every project)
# <repo-root>/.superpowers-models.conf   (this project; may be committed)
level.1 = haiku
level.2 = sonnet
level.3 = opus
level.4 = fable              # extra levels are allowed
role.explorer = 1
role.tech-lead = 3
role.implementer = ask       # or a fixed level: 2
role.test-writer = implementer
role.reviewer = 2
role.final-reviewer = 3
ask.coding = per-plan        # per-plan | per-task | never
```

`$SUPERPOWERS_MODELS_CONF` names one more file, highest priority. If they
ask you to change their setup, edit their layer — never the bundled
`models.conf`, which updates replace.

## Asking for the coding level

When `role.implementer` is `ask`, the implementation level is your human
partner's call. Ask **once per plan**, before the first implementation
task (subagent or inline) — not per task, unless `ask.coding = per-task`.
Use the level names `show` printed:

> **Coding level for this plan?** 1 = haiku · 2 = sonnet · 3 = opus
> I recommend **2**, because <one sentence from the plan: how much
> judgment the tasks need>. Or **auto**: I pick per task from each task's
> Complexity line (here: <k> × 1, <m> × 2, <n> × 3).

Then wait for the answer — this is the one question a running plan asks.
Record it in the ledger: `Coding level: <N|auto> — chosen by <partner|recommendation>`.
After compaction, read it from the ledger; never ask again.

- **A number:** every implementer dispatch uses that level.
- **auto:** each task's `**Complexity:**` line is its level. A task with
  no Complexity line gets your recommendation by the heuristic below.
- **`ask.coding = never`:** don't ask; use auto and ledger
  `Coding level: auto — chosen by config`.
- **`ask.coding = per-task`:** ask before each task with that task's
  recommendation. This is your human partner's explicit choice, so it
  overrides "continuous execution" for this one question.

### The recommendation

Recommend from the plan, not from habit:

| Signal in the task | Level |
|--------------------|-------|
| The plan text holds the complete code; transcription plus tests | 1 |
| 1–2 files, full spec, mechanical change | 1 |
| Several files with integration concerns, prose spec, debugging | 2 |
| Design judgment, broad codebase understanding, subtle concurrency or security | 3 |

For a whole-plan number, recommend the level most tasks need; if one or
two tasks need more, say so and offer auto. Cheapest models routinely take
2–3× the turns on multi-step work — on prose-only tasks, 2 is the honest
floor.

## Planning is a tech-lead job

Design docs and implementation plans are written at the `tech-lead`
level. If your session's model is below that level's model and you can
dispatch subagents, dispatch a `tech-lead` subagent to draft the plan from
the approved spec (with superpowers:writing-plans), then read and check
the plan yourself before handing it to your human partner. If your session
already runs at or above that level, or you cannot dispatch, write it
yourself.

Code reading for a plan or design — "how does this work today" — goes to
an `explorer` when it would mean reading many files; you get the answer,
not the file dumps. One or two files you read yourself.

## Escalation

When a dispatched seat fails, triage before you escalate — only one kind
of failure is fixed by a stronger model:

| Failure | Sign | Fix |
|---------|------|-----|
| Spec gap | It built the wrong thing faithfully | Fix the brief, same level |
| Environment | Tool, dependency, path, or permission broke | Fix the environment, same level |
| Capability | Right brief, working env, still wrong or stuck | Re-dispatch at level + 1 |
| Unverifiable | Nothing can show it works | Add a test hook or ask your human partner |

At most three dispatches of one task at the same level. Escalation stops
at the highest configured level; past that, the task is BLOCKED — rule on
it per the executing skill. Record every escalation in the ledger:
`Task <N>: escalated <from>→<to> — <failure kind> — <one line>`.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I know sonnet is fine here, no need to run the script" | Your partner may have remapped level 2. Resolve. |
| "I'll leave the model out, it's simpler" | Omitted = your session's model, usually the priciest. Always pass it. |
| "Asking about the level interrupts the plan" | It is the one question this plan asks, once, before Task 1. It is their money and their code. |
| "They said 1, but this task is hard — I'll quietly use 3" | Their level stands. If a task fails on capability, escalate visibly and ledger it. |
| "The reviewer can be the same cheap model as the implementer" | Reviewers have their own level. A reviewer that can't see the bug is a rubber stamp. |
| "I'm on a strong model, I'll explore myself" | Twenty file reads in your context cost every later turn. Send an explorer. |

## Credit

Levels, the tier plan, failure triage, and the per-unit dispatch cap are
adapted from [midego1/claude-orchestrate](https://github.com/midego1/claude-orchestrate)
(MIT). Configuration, roles, and the coding-level question are this
fork's.
