#!/usr/bin/env bash
# Structural tests for the role agents in agents/: one per orchestration
# role, frontmatter Claude Code can load, models matching the bundled
# levels, read-only seats without edit tools, and the wshobson/agents
# attribution its MIT license requires.
#
# Usage: tests/orchestrating-models/test-role-agents.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
AGENTS="$REPO_ROOT/agents"
MODELS="$REPO_ROOT/skills/orchestrating-models/scripts/models"
SKILL="$REPO_ROOT/skills/orchestrating-models/SKILL.md"

# Resolve against the bundled defaults only.
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT
export XDG_CONFIG_HOME="$TEST_ROOT/xdg"
unset SUPERPOWERS_MODELS_CONF

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

# field FILE KEY: the value of KEY in FILE's leading frontmatter block.
field() {
  awk -v k="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, k ":") == 1 { sub("^" k ":[ \t]*", ""); print; exit }
  ' "$1"
}

ROLES="explorer tech-lead implementer reviewer final-reviewer"
READ_ONLY="explorer reviewer final-reviewer"

echo "Role agents:"
for role in $ROLES; do
  f="$AGENTS/$role.md"
  if [ ! -f "$f" ]; then fail "$role: agents/$role.md exists"; continue; fi

  [ "$(field "$f" name)" = "$role" ] && pass "$role: name matches file" \
    || fail "$role: name matches file (got '$(field "$f" name)')"
  [ -n "$(field "$f" description)" ] && pass "$role: has description" \
    || fail "$role: has description"
  [ -n "$(field "$f" tools)" ] && pass "$role: declares tools" \
    || fail "$role: declares tools"

  got="$(field "$f" model)"
  if [ "$role" = implementer ]; then
    want=inherit
  else
    want="$(cd "$TEST_ROOT" && "$MODELS" model "$role")"
  fi
  [ "$got" = "$want" ] && pass "$role: frontmatter model = bundled default ($want)" \
    || fail "$role: frontmatter model = bundled default (want $want, got $got)"

  grep -q 'wshobson/agents' "$f" && pass "$role: credits wshobson/agents" \
    || fail "$role: credits wshobson/agents"
  grep -q "superpowers:$role" "$SKILL" && pass "$role: named in orchestrating-models" \
    || fail "$role: named in orchestrating-models"
done

echo "Read-only seats:"
for role in $READ_ONLY; do
  tools="$(field "$AGENTS/$role.md" tools)"
  if printf '%s\n' "$tools" | grep -Eq '(^|[ ,])(Write|Edit|NotebookEdit)($|[ ,])'; then
    fail "$role: no edit tools (has: $tools)"
  else
    pass "$role: no edit tools"
  fi
done

echo "Layout:"
extra=""
for f in "$AGENTS"/*.md; do
  [ -e "$f" ] || continue
  b="$(basename "$f" .md)"
  case " $ROLES " in
    *" $b "*) ;;
    *) extra="$extra $b" ;;
  esac
done
[ -z "$extra" ] && pass "no non-role .md in agents/ (each would load as an agent)" \
  || fail "no non-role .md in agents/ (found: $extra)"
grep -q 'Copyright (c) 2024 Seth Hobson' "$AGENTS/LICENSE-wshobson-agents.txt" 2>/dev/null \
  && pass "wshobson/agents MIT notice is shipped" \
  || fail "wshobson/agents MIT notice is shipped"

echo
if [ "$FAILURES" -eq 0 ]; then echo "All role-agent tests passed."; else echo "$FAILURES failure(s)."; exit 1; fi
