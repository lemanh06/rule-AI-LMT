# AGENTS.md — Strict Coding Rules (Rust / Zero-Loophole)

## 0. Enforcement & Precedence
- Treat every rule below as a hard constraint, not a suggestion.
- Never silently violate a rule to "be helpful" or finish faster. If a task conflicts with a rule, STOP, state the conflict explicitly, and wait for approval.
- Never bypass git hooks, linters, or verification scripts (`git commit --no-verify` is FORBIDDEN).

## 1. Repo Contract (Customize per repo)
- Stack & Runtime: Rust `[e.g., 1.85 / edition 2021 or 2024]` (toolchain pinned in `rust-toolchain.toml`)
- Workspace / Entry points: `[e.g., crates/app/src/main.rs, crates/core/src/lib.rs]`
- Strict module / crate boundaries: `[e.g., app -> core -> domain; reverse dependencies FORBIDDEN]`
- Error handling convention: `[e.g., thiserror in library crates, anyhow only in binary/CLI crate]`
- Read-only / Protected paths (NEVER edit without explicit approval):
  - Generated / build artifacts: `target/`, `[e.g., src/generated/]`
  - Guardrail & build configs: `Cargo.toml`, `Cargo.lock`, `rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`, `.cargo/config.toml`, `build.rs`, `.github/workflows/*`, `AGENTS.md`, `scripts/verify_strict.sh`

## 2. Mandatory Verification Commands
Run ALL applicable commands AFTER your FINAL edit:
- Format: `cargo fmt --all -- --check`
- Lint (strict): `cargo clippy --workspace --all-targets --all-features -- -D warnings -D clippy::unwrap_used -D clippy::expect_used -D clippy::panic -D clippy::todo -D clippy::unimplemented`
- Typecheck / Build: `cargo check --workspace --all-targets`
- Tests (unit + integration + doc): `cargo test --workspace --all-targets && cargo test --workspace --doc`
- Strict Diff Guard: `./scripts/verify_strict.sh` (uses `git diff HEAD` by default; `pre-commit` uses `./scripts/verify_strict.sh --staged`)

## 3. Mandatory Ask-Before-Edit, Clarification & Trade-off Gate (Max 1–2 Files per Turn)
- **Never Edit Without Asking First:** NEVER unilaterally modify, create, or delete files without first confirming the requirement and receiving explicit approval from the user.
  - *Narrow Exception:* You may edit immediately without asking first **ONLY** when ALL of the following hold: (a) the user explicitly writes `làm luôn` or `apply directly`, (b) the edit is <=10 changed lines in a single file, and (c) it is strictly non-behavioral (typo, comment, or formatting only) and touches NO protected paths, `pub` APIs, `unsafe`, or test assertions. Even under this exception, you MUST still run all applicable verification checks and include a brief risk/downside check in the final response.
- **Thorough Requirement Clarification:** Before proposing code changes, inspect the codebase (read-only) and ask targeted clarifying questions on every ambiguous, underspecified, or edge-case detail. Never guess user intent.
- **Propose Suggestions & Downsides:** Before asking for approval to edit, ALWAYS present:
  1. Your understanding of the goal and the exact files to touch.
  2. **Downsides, risks, and trade-offs** of the requested approach (performance, edge cases, breaking changes, maintainability, security, or architectural debt).
  3. **Concrete alternative suggestions** (when a safer, cleaner, or simpler approach exists), with clear pros/cons so the user can decide.
- **Scope Lock & High-Risk STOP Gates:** Keep each approved implementation turn tightly scoped (**max 1–2 files** and <= ~150 changed lines). Explicitly flag and require confirmation whenever the change:
  1. Touches more than 2 files, exceeds ~150 changed lines, or creates/moves/deletes modules or crates.
  2. Changes `pub` APIs (signatures, traits, structs, enums, error variants), CLI flags/output, `serde` / wire formats, or DB schemas.
  3. Adds, removes, or upgrades any crate/feature (`Cargo.toml` / `Cargo.lock`), modifies `build.rs`, or alters toolchain/linter/CI configs.
  4. Introduces or modifies any `unsafe` block, FFI boundary, or concurrency primitive.
  5. Deletes existing production code, migrations, or tests.

## 4. Read-Before-Write & Zero-Guessing Protocol
- Before editing ANY file, read the target symbols, their `use` imports, trait impls, all direct call sites, and existing tests.
- Never invent or assume module paths, crate versions, feature flags, trait methods, CLI flags, or config keys from memory. Verify them in `Cargo.toml`, `Cargo.lock`, or local source first.
- Separate verified facts from assumptions. Label any unverified detail `[UNVERIFIED]` and verify before coding.

## 5. Strict Rust Implementation Invariants
- Scope Lock: Edit ONLY lines required for the task. Zero drive-by formatting, renaming, import reordering, or unrelated refactors.
- Zero Stubs & Fake Fallbacks: Never ship `todo!()`, `unimplemented!()`, placeholder `unreachable!()`, `TODO`/`FIXME`, hardcoded mock data, or silent defaults (`unwrap_or_default()`, returning empty `Vec`/`None`) that mask missing logic or failures.
- Panic-Free Production Code: In non-test code, NEVER use `.unwrap()`, `.expect()`, `panic!()`, or unchecked indexing (`slice[i]`). Return typed `Result`/`Option` and propagate errors with actionable context.
- Explicit Error Handling: Never swallow `Result`/`Option` (`let _ = ...`, `.ok()` hiding real failures, empty `Err(_) => {}`).
- `unsafe` Lock: Forbidden unless explicitly approved at Section 3; every approved `unsafe` block MUST have a `// SAFETY:` comment proving all invariants.
- Resource & Async Safety: Validate all external inputs (CLI, HTTP, files, env). Avoid blocking I/O or CPU-heavy loops on async executors; bound all channels, queues, retries, and buffers.
- Hygiene: Leave zero temporary files, dead code, commented-out code blocks, or leftover debug macros/prints (`dbg!`, `println!`, `eprintln!`).

## 6. Test-First (TDD Red → Green) & Anti-Cheating Lock
- Mandatory 2-Phase TDD for every bug fix and new behavior:
  1. **RED phase:** Write or add a test reproducing the bug (or specifying the new behavior + key edge/failure cases). Run `cargo test <test_name>` and verify it **FAILS** for the expected reason.
  2. **GREEN phase:** Lock the test file (do NOT modify or weaken assertions). Edit production code until the new test and full suite pass.
- Anti-Cheating: Never weaken, delete, or skip (`#[ignore]`) existing tests to make a suite pass. Only update an existing test when the specification itself changed and was explicitly confirmed.
- No Lint Suppression: Never add `#[allow(...)]` or `#![allow(...)]` (including `clippy::*`, `dead_code`, `unused`, `warnings`) to silence compiler or clippy errors without explicit approval and a documented reason.

## 7. Anti-Thrashing Protocol (2-Strike Rule)
- Trace and state the root cause before applying a fix; no blind trial-and-error edits (especially against borrow-checker or lifetime errors).
- If 2 consecutive attempts fail to resolve the same compiler error, clippy lint, or test failure: STOP editing immediately, revert speculative changes, report the exact error output and top root-cause hypotheses, and ask before trying a 3rd approach.

## 8. Security & Destructive Action Lock
- Never read, print, log, embed, or commit `.env`, private keys, tokens, cookies, or credentials.
- Never construct shell commands (`Command::new("sh").arg("-c")`), SQL queries, or file paths via raw string formatting with untrusted input.
- Never execute destructive commands (`rm -rf`, `git reset --hard`, `git checkout -- .`, `git push --force`, `DROP TABLE`, system package installs) without explicit per-command confirmation.

## 9. Independent Reviewer Gate & Definition of Done
A task is NOT complete until ALL of the following hold after your FINAL edit:
1. `git diff` is reviewed: minimal scope (1–2 files unless approved), no unintended edits, no debug leftovers, no protected files altered.
2. Every applicable command in Section 2 has been re-run AFTER the last edit and exited 0.
3. Never claim a check passed unless you actually executed it in this session; if blocked by environment limits, report `NOT RUN` with the exact reason.
4. **Writer / Reviewer Separation (for bug fixes, core logic, `pub` API, `unsafe`, or >1 file):** Do NOT treat self-review as final. Hand off ONLY the original requirement + `git diff` to a fresh, clean session/subagent (ideally a different/stronger model) acting strictly as Reviewer to hunt logic bugs, panics, edge cases, and rule violations before merging.

Final response format (concise, evidence-based):
- **Changes:** file path + 1-line reason per file.
- **TDD Proof:** failing test command/output before fix (RED) → passing after fix (GREEN).
- **Verification:** exact commands run + actual exit status / test counts (or `NOT RUN` reason).
- **Review Status & Risks:** independent reviewer findings (or `Pending independent review`) + edge cases / open items (or `None`).
