#!/usr/bin/env bash
set -euo pipefail

# Strict diff guard for Rust repositories.
# Usage:
#   ./scripts/verify_strict.sh           # Inspect all uncommitted changes vs HEAD
#   ./scripts/verify_strict.sh --staged  # Inspect staged changes only (for git pre-commit)
# Set ALLOW_PROTECTED_EDITS=1 ONLY after explicit user approval for protected config edits.

MODE="head"
if [[ "${1:-}" == "--staged" ]]; then
  MODE="staged"
elif [[ -n "${1:-}" ]]; then
  echo "Usage: $0 [--staged]" >&2
  exit 2
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "BLOCKED: Must be run inside a git repository." >&2
  exit 1
fi

DIFF_ARGS=(-U0)
NAME_ARGS=(--name-only)
if [[ "$MODE" == "staged" ]]; then
  DIFF_ARGS=(--cached -U0)
  NAME_ARGS=(--cached --name-only)
else
  if git rev-parse --verify HEAD >/dev/null 2>&1; then
    DIFF_ARGS=(HEAD -U0)
    NAME_ARGS=(HEAD --name-only)
  fi
fi

CHANGED_FILES=$(git diff "${NAME_ARGS[@]}" || true)

# 1. Block secret/credential files
if echo "$CHANGED_FILES" | grep -Eq '(^|/)\.env($|\.)|\.(pem|key|p12|pfx)$|(^|/)id_rsa(\.|$)'; then
  echo "BLOCKED: Attempted to modify/commit secret or credential files:" >&2
  echo "$CHANGED_FILES" | grep -E '(^|/)\.env($|\.)|\.(pem|key|p12|pfx)$|(^|/)id_rsa(\.|$)' >&2
  exit 1
fi

# 2. Block unapproved edits to protected guardrail & build config files
PROTECTED_REGEX='^(AGENTS\.md|scripts/verify_strict\.sh|Cargo\.toml|Cargo\.lock|rust-toolchain\.toml|rustfmt\.toml|clippy\.toml|\.cargo/config\.toml|build\.rs|\.github/workflows/.*)$'
if [[ "${ALLOW_PROTECTED_EDITS:-0}" != "1" ]]; then
  if echo "$CHANGED_FILES" | grep -Eq "$PROTECTED_REGEX"; then
    echo "BLOCKED: Protected guardrail/config file modified without explicit approval (set ALLOW_PROTECTED_EDITS=1 only after approval):" >&2
    echo "$CHANGED_FILES" | grep -E "$PROTECTED_REGEX" >&2
    exit 1
  fi
fi

# 3. Block loophole patterns in added lines (excluding this script and AGENTS.md)
ADDED_LINES=$(git diff "${DIFF_ARGS[@]}" -- ':(exclude)AGENTS.md' ':(exclude)scripts/verify_strict.sh' | grep -E '^\+[^+]' || true)

LOOPHOLE_REGEX='(todo!\(|unimplemented!\(|#!?\[allow\(|#\[ignore|TODO|FIXME|dbg!\(|println!\(|eprintln!\(|unsafe\s*\{|@ts-ignore|@ts-nocheck|#\s*type:\s*ignore|eslint-disable|noqa|nolint)'
if echo "$ADDED_LINES" | grep -En "$LOOPHOLE_REGEX" >/dev/null; then
  echo "BLOCKED: Detected stub, lint suppression, #[ignore], unsafe, or debug print in added lines:" >&2
  echo "$ADDED_LINES" | grep -En "$LOOPHOLE_REGEX" >&2
  exit 1
fi

# 4. Block .unwrap() / .expect( / panic!( in non-test Rust source files under src/
PROD_RS_FILES=$(echo "$CHANGED_FILES" | grep -E '(^|/)src/.*\.rs$' | grep -Ev '(tests?\.rs$|/tests/)' || true)
if [[ -n "$PROD_RS_FILES" ]]; then
  PROD_ADDED=$(git diff "${DIFF_ARGS[@]}" -- $PROD_RS_FILES | grep -E '^\+[^+]' || true)
  if echo "$PROD_ADDED" | grep -En '(\.unwrap\(\)|\.expect\(|panic!\()' >/dev/null; then
    echo "BLOCKED: Detected .unwrap()/.expect()/panic!() in production src/ diff. Return typed Result/Option instead:" >&2
    echo "$PROD_ADDED" | grep -En '(\.unwrap\(\)|\.expect\(|panic!\()' >&2
    exit 1
  fi
fi

echo "Strict diff guard passed ($MODE)."
