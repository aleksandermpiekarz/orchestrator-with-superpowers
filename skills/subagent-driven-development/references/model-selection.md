# Model Selection (subagent-driven development)

Every seat's model comes from superpowers:orchestrating-models — your human
partner's configured roles and levels — never from taste or memory.

- **At setup**, run `bash ../orchestrating-models/scripts/models show` by its absolute
  path, from the working tree you're executing in. If the implementer role
  is `ask` and the ledger has no `Coding level:` line, ask the coding-level
  question exactly as orchestrating-models words it — once, before Task 1 —
  and ledger the answer. This is the one question a running plan asks; it
  is not a check-in.
- **Implementer:** the coding level (in `auto`, the task's `**Complexity:**`
  line) → `bash ../orchestrating-models/scripts/models model implementer LEVEL`, run by its absolute
  path. If the implementer role is a fixed level, `bash ../orchestrating-models/scripts/models model implementer`
  by its absolute path.
- **Task reviewer and scoped re-reviewer:** `bash ../orchestrating-models/scripts/models model reviewer`
  by its absolute path.
- **Final whole-branch reviewer:** `bash ../orchestrating-models/scripts/models model final-reviewer`
  by its absolute path.
- **Explorer** (code reading you would otherwise do in your own context,
  e.g. answering an implementer's NEEDS_CONTEXT): `bash ../orchestrating-models/scripts/models model explorer`
  by its absolute path.
- **Fix-loop rounds 4-5 and capability escalations:** implementer level + 1
  (`bash ../orchestrating-models/scripts/models model-for-level N` by its absolute path), capped at
  the highest configured level. Triage first, per orchestrating-models'
  Escalation table: only capability failures go up a level.

**Agent types (Claude Code):** dispatch each seat as this plugin's role
agent: `superpowers:implementer` for implementers and fix rounds,
`superpowers:reviewer` for task reviewers and re-reviewers,
`superpowers:final-reviewer` for the final review, `superpowers:explorer`
for code reading. The prompt templates still say `general-purpose`, which
is the fallback on harnesses without plugin agents. The role agents carry
the seat's tool limits (reviewers cannot edit) and file-ownership rules;
the template's prompt is still the whole brief.

**Always specify the model explicitly when dispatching a subagent.** An
omitted model inherits your session's model — often the most capable and
most expensive — which silently defeats your human partner's configuration.

**Your human partner's level stands.** If they chose level 1 and a task
fails on capability, escalate visibly and ledger it
(`Task <N>: escalated 1→2 — capability — <one line>`); never quietly start
a task above their level.
