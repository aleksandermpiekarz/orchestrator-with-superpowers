---
name: testing-after-implementation
description: Use when implementing any feature or bugfix — after the code works and before you commit or call it done — to write tests that are proven able to fail
---

# Testing After Implementation

## Overview

Build it. Then write the tests. Then **break the code on purpose and
watch every test you wrote fail.** Restore. Green. Commit.

**Core principle:** a test you have never seen fail proves nothing. Test-
first gets that proof by writing the test before the code; this skill
gets it by breaking the code after. The proof is not optional — only its
timing moved.

**Violating the letter of the rules is violating the spirit of the rules.**

## When to Use

**Always, before commit:**
- New features
- Bug fixes (see Bug Fixes below — the order matters there)
- Refactoring (the existing tests are your net; run them first)
- Behavior changes

**Exceptions (ask your human partner):**
- Throwaway prototypes and spikes
- Generated code
- Configuration and prose with no behavior

Thinking "this one doesn't need tests"? Name the break it would let
through. If you can name one, it needs a test.

## The Iron Law

```
NO COMMIT WITHOUT TESTS YOU HAVE WATCHED FAIL AGAINST BROKEN CODE
```

"Tests pass" is half the evidence. The other half is "and they fail when
the behavior is wrong."

## The Cycle

```dot
digraph test_after {
    rankdir=LR;
    impl [label="IMPLEMENT\nsmallest code\nthe task needs", shape=box, style=filled, fillcolor="#ccccff"];
    write [label="WRITE TESTS\neach names\nthe break it catches", shape=box];
    green [label="GREEN\nrun, all pass", shape=box, style=filled, fillcolor="#ccffcc"];
    brk [label="BREAK\nsabotage the code\nthe test guards", shape=box, style=filled, fillcolor="#ffcccc"];
    red [label="Test fails\nfor the right\nreason?", shape=diamond];
    restore [label="RESTORE\nre-run, green;\nfull suite", shape=box, style=filled, fillcolor="#ccffcc"];
    commit [label="COMMIT", shape=ellipse];

    impl -> write -> green;
    green -> brk [label="yes"];
    green -> impl [label="no: fix code,\nnot test"];
    brk -> red;
    red -> restore [label="yes"];
    red -> write [label="no: test is\ntautological"];
    restore -> commit;
}
```

### 1. IMPLEMENT

Write the smallest code the task asks for. YAGNI: no options, hooks, or
"while I'm here" improvements the spec didn't request. Run it once by
hand if that's quick — it tells you the happy path works, nothing more.

### 2. WRITE TESTS

Read [writing-good-tests.md](writing-good-tests.md) before writing or
changing tests. For each test, first answer: **what production change
would make this fail?** Then write it.

Writing tests after the code has one specific danger: you test what the
code *does* instead of what it *should do*. Counter it:

- **Derive expected values from the spec, the brief, or by hand** — never
  by running your implementation and pasting its output in.
- **Re-read the requirements, not your code,** to list cases: every
  stated behavior, every boundary (zero, empty, one, many, max), every
  error path, every input class the plan's Review Focus names.
- **Ask what you didn't implement.** The edge case you forgot in the code
  is the one you'll forget in the tests unless you go looking from the
  spec side.

<Good>
```typescript
test('retries a failing operation until it succeeds on the 3rd attempt', async () => {
  let attempts = 0;
  const op = async () => { if (++attempts < 3) throw new Error('fail'); return 'ok'; };
  expect(await retryOperation(op)).toBe('ok');
  expect(attempts).toBe(3);
});
```
One behavior, real code, expected values from the spec.
</Good>

<Bad>
```typescript
test('retry works', async () => {
  const expected = await retryOperation(sampleOp); // output of the code under test
  expect(await retryOperation(sampleOp)).toEqual(expected);
});
```
Mirror assertion: passes whatever `retryOperation` does.
</Bad>

### 3. GREEN

Run the new tests. All pass, output pristine (no warnings, no noise).

**A test fails?** Decide which is wrong with the spec in hand. Usually
it's the code: fix the code, not the assertion. Changing an assertion to
match the code needs a reason you can state from the spec.

### 4. BREAK — the step that makes test-after honest

For each test (or each group guarding one behavior), sabotage the exact
code it guards and run it:

| Guarding | Sabotage |
|----------|----------|
| A new branch / condition | Invert it, or delete the branch |
| A computed value | Return a constant, off-by-one, or empty/default |
| A side effect (write, call, event) | Comment it out |
| Validation | Remove the check |
| A bug fix | Revert the fix (`git stash` the fix, or undo the lines) |

Confirm:
- The test **fails** (an assertion, not a crash in setup or a typo)
- It fails **for the reason it names**
- Every test you wrote failed under at least one sabotage

**A test still passes against broken code?** It's tautological, too
loose, or testing something else. Rewrite it and break again. Never keep
it "for coverage".

**Sabotage nothing catches?** That behavior is unprotected: write the
missing test.

Keep sabotage small, one at a time, and in the working tree only — never
commit it.

### 5. RESTORE

Undo every sabotage (`git diff` must show only your intended change).
Re-run the new tests: green. Then run **the project's whole suite**
(`npm test`, bare `pytest`, `cargo test` — whatever the repo uses), even
if your task named one test file. A scope statement bounds the
deliverable, not your verification. Any failure that run shows —
including one you didn't cause — goes in your report by name.

### 6. COMMIT

Code and tests in the same commit (or the same task's commits). Tests
ship with the implementation; "tests in a follow-up" is not a thing.

## Bug Fixes

Order matters more for bugs, because the bug is the thing the test must
prove it catches:

1. **Reproduce** the bug before touching code — a failing command, a
   script, a manual run with the exact input. Write down what you saw.
2. **Fix** the root cause (superpowers:systematic-debugging if the cause
   isn't obvious).
3. **Write the regression test** with the reproducing input.
4. **Revert the fix → run → the test MUST fail** with the original
   symptom. **Restore → run → pass.**
5. Full suite, commit.

A regression test you never ran against the unfixed code is a guess.

## Evidence (what you report)

When you report a task (implementer report, ledger line, PR text), the
testing evidence is three runs, each with the command and the relevant
output lines:

- **GREEN:** the new tests passing against your implementation
- **BROKEN → RED:** what you sabotaged, and the failing output
- **RESTORED → GREEN:** the whole suite passing after restore

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "Tests pass, done" | Passing proves only that the test and the code agree. Break the code; if the test still passes, it proves nothing. |
| "Breaking the code is busywork" | It's one edit and one run per behavior. It's the only thing separating a test from a decoration. |
| "I'll write the tests in a follow-up" | Untested code shipped is code nobody will test. Tests are part of the task. |
| "I'll take the expected value from running the code" | Then the test asserts the current behavior, bugs included. Derive it from the spec or by hand. |
| "Too simple to test" | Simple code breaks. Name the break; if you can, test it. |
| "Already manually tested" | Manual runs leave no record and don't re-run on the next change. Keep the manual run as a reproduction, then automate it. |
| "My test failed during BREAK because setup crashed — counts as red" | A crash is not the assertion firing. Fix the sabotage so the code runs and returns the wrong thing. |
| "The test passes against broken code, but coverage went up" | Coverage of a test that can't fail is zero. Rewrite it. |
| "I'll leave the sabotage line, it's commented out" | Restore exactly. `git diff` shows only the intended change. |
| "The old suite doesn't matter, I only touched this file" | Run the whole suite. Your change can break what it doesn't touch. |

## Red Flags — STOP

- Committing with tests you never saw fail
- Expected values copied from your code's own output
- A test that passed under every sabotage
- "I'll add tests later"
- Changing an assertion to match the code without a spec reason
- Sabotage left in the tree
- Only the new test file ran, never the suite

## Verification Checklist

- [ ] Every new or changed behavior has a test naming its break
- [ ] Expected values come from the spec/brief or by hand
- [ ] New tests pass (GREEN)
- [ ] Each test failed for its stated reason against sabotaged code (BROKEN → RED)
- [ ] Every sabotage restored; `git diff` shows only intended changes
- [ ] Whole suite passes, output pristine (RESTORED → GREEN)
- [ ] Mocks only where unavoidable, asserting real behavior

Can't check every box? You're not done.

## When Stuck

| Problem | Solution |
|---------|----------|
| Can't think how to test it | Write the assertion first: what would a user observe? |
| Test needs huge setup | The code is too coupled. Simplify the interface, or extract helpers. |
| Must mock everything | Inject the dependency; mock only the slow/external level. |
| Can't break it without breaking everything | The code does too much in one place — test at a smaller seam. |
