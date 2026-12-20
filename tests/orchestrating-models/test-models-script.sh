#!/usr/bin/env bash
# Behavior tests for skills/orchestrating-models/scripts/models: layered
# config resolution, role references, `ask`, and error exits.
#
# Usage: tests/orchestrating-models/test-models-script.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MODELS="$REPO_ROOT/skills/orchestrating-models/scripts/models"

FAILURES=0
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

# Isolate from the real user config and any env override.
export XDG_CONFIG_HOME="$TEST_ROOT/xdg"
unset SUPERPOWERS_MODELS_CONF
mkdir -p "$XDG_CONFIG_HOME/superpowers"

PROJECT="$TEST_ROOT/project"
mkdir -p "$PROJECT"
git -C "$PROJECT" init -q
NOREPO="$TEST_ROOT/norepo"
mkdir -p "$NOREPO"

# run ARGS...: sets OUT (stdout), ERR (stderr), CODE.
run() {
  set +e
  OUT=$("$MODELS" "$@" 2>"$TEST_ROOT/err")
  CODE=$?
  set -e
  ERR=$(cat "$TEST_ROOT/err")
}

check() { # description, expected-code, expected-stdout
  if [ "$CODE" = "$2" ] && [ "$OUT" = "$3" ]; then
    echo "  [PASS] $1"
  else
    echo "  [FAIL] $1"
    echo "    expected code=$2 out=[$3]"
    echo "    got      code=$CODE out=[$OUT] err=[$ERR]"
    FAILURES=$((FAILURES + 1))
  fi
}

check_err() { # description, expected-code, stderr-substring
  if [ "$CODE" = "$2" ] && [[ $ERR == *"$3"* ]]; then
    echo "  [PASS] $1"
  else
    echo "  [FAIL] $1"
    echo "    expected code=$2 stderr containing [$3]"
    echo "    got      code=$CODE out=[$OUT] err=[$ERR]"
    FAILURES=$((FAILURES + 1))
  fi
}

reset_layers() {
  rm -f "$XDG_CONFIG_HOME/superpowers/models.conf" "$PROJECT/.superpowers-models.conf"
  unset SUPERPOWERS_MODELS_CONF
}

echo "defaults"
run -C "$PROJECT" model explorer;        check "explorer -> haiku" 0 haiku
run -C "$PROJECT" model tech-lead;       check "tech-lead -> opus" 0 opus
run -C "$PROJECT" model reviewer;        check "reviewer -> sonnet" 0 sonnet
run -C "$PROJECT" model final-reviewer;  check "final-reviewer -> opus" 0 opus
run -C "$PROJECT" level implementer;     check "implementer level is ask" 0 ask
run -C "$PROJECT" model implementer;     check_err "implementer without LEVEL exits 3" 3 "ask your human partner"
run -C "$PROJECT" model implementer 2;   check "implementer with LEVEL 2 -> sonnet" 0 sonnet
run -C "$PROJECT" level test-writer;     check "test-writer follows implementer (ask)" 0 ask
run -C "$PROJECT" model test-writer 1;   check "test-writer with LEVEL 1 -> haiku" 0 haiku
run -C "$PROJECT" levels;                check "levels lists ascending" 0 "$(printf '1=haiku\n2=sonnet\n3=opus')"
run -C "$PROJECT" ask-coding;            check "ask.coding default per-plan" 0 per-plan

echo "layers"
reset_layers
printf 'level.2 = sonnet-user\nrole.reviewer = 3\n' >"$XDG_CONFIG_HOME/superpowers/models.conf"
run -C "$PROJECT" model-for-level 2;     check "user layer overrides bundled level" 0 sonnet-user
run -C "$PROJECT" model reviewer;        check "user layer overrides bundled role" 0 opus
printf 'level.2 = sonnet-project\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" model-for-level 2;     check "project layer overrides user" 0 sonnet-project
run -C "$PROJECT" model reviewer;        check "user role survives project layer" 0 opus
printf 'level.2 = sonnet-env\n' >"$TEST_ROOT/env.conf"
export SUPERPOWERS_MODELS_CONF="$TEST_ROOT/env.conf"
run -C "$PROJECT" model-for-level 2;     check "env layer overrides project" 0 sonnet-env
unset SUPERPOWERS_MODELS_CONF
run -C "$NOREPO" model-for-level 2;      check "outside a repo: project layer skipped" 0 sonnet-user

echo "syntax"
reset_layers
printf '# comment\r\n\r\n\tlevel.1\t=\tclaude-haiku-5-5   # trailing\r\nrole.implementer=2\r\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" model-for-level 1;     check "tabs, CRLF, comments, no spaces" 0 claude-haiku-5-5
run -C "$PROJECT" model implementer;     check "implementer pinned to a level" 0 sonnet
run -C "$PROJECT" model test-writer;     check "test-writer follows pinned implementer" 0 sonnet
printf 'level.4 = fable\nrole.implementer = 4\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" model implementer;     check "extra level 4 usable" 0 fable

echo "errors"
reset_layers
run -C "$PROJECT" model architect;       check_err "unknown role exits 2" 2 "unknown role: architect"
run -C "$PROJECT" model-for-level 7;     check_err "undefined level exits 2" 2 "level 7 is not defined"
run -C "$PROJECT" model implementer 9;   check_err "undefined LEVEL answer exits 2" 2 "level 9 is not defined"
printf 'role.reviewer = 5\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" model reviewer;        check_err "role on undefined level exits 2" 2 "level 5 is not defined"
printf 'role.a = b\nrole.b = a\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" level a;               check_err "role loop exits 2" 2 "loop"
printf 'just words\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" show;                  check_err "malformed line names file:line" 2 ".superpowers-models.conf:1"
printf 'colour = blue\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" show;                  check_err "unknown key exits 2" 2 "unknown key: colour"
printf 'ask.coding = sometimes\n' >"$PROJECT/.superpowers-models.conf"
run -C "$PROJECT" show;                  check_err "bad ask.coding exits 2" 2 "ask.coding must be"
reset_layers
export SUPERPOWERS_MODELS_CONF="$TEST_ROOT/does-not-exist.conf"
run -C "$PROJECT" show;                  check_err "missing env file exits 2" 2 "missing file"
unset SUPERPOWERS_MODELS_CONF

echo "show"
reset_layers
run -C "$PROJECT" show
if [ "$CODE" = 0 ] && [[ $OUT == *"implementer"*"ask your human partner"* ]] && [[ $OUT == *"explorer         level 1 -> haiku"* ]]; then
  echo "  [PASS] show prints the resolved roles"
else
  echo "  [FAIL] show prints the resolved roles"
  echo "$OUT" "$ERR"
  FAILURES=$((FAILURES + 1))
fi

if [ "$FAILURES" -ne 0 ]; then
  echo "FAIL: $FAILURES check(s) failed"
  exit 1
fi
echo "PASS: models script"
