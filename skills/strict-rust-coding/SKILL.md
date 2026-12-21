---
name: strict-rust-coding
description: >-
  ALWAYS activate and enforce on every coding, bug-fixing, refactoring, testing,
  and code review task across all repositories (with strict Rust/Cargo defaults).
  Enforces zero-loophole engineering rules: mandatory ask-before-edit (never
  modify without explicit user approval), thorough requirement clarification with
  suggestions and downsides/trade-offs, 1–2 file scope lock, read-before-write
  zero-guessing, panic-free/stub-free implementation, mandatory 2-phase TDD (RED
  fail proof before GREEN fix), 2-strike anti-thrashing, protected guardrail
  configs, and independent Writer/Reviewer separation.
---

# Strict Zero-Loophole Coding Rules (Rust & All Tasks)

Apply every rule below as a **hard constraint** on all coding, debugging, refactoring, and testing tasks. Never silently violate a rule to finish faster; if a task conflicts with a rule, STOP, state the conflict explicitly, and wait for approval. Never bypass hooks or checks (`git commit --no-verify` is FORBIDDEN).

## 1. Mandatory Ask-Before-Edit, Clarification & Trade-off Gate (Max 1–2 Files per Turn)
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
  3. Adds, removes, or upgrades any dependency/feature (`Cargo.toml`, `Cargo.lock`, lockfiles), modifies `build.rs`, or alters toolchain/linter/CI configs (`rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`, `.cargo/config.toml`, `.github/workflows/*`, `AGENTS.md`, `scripts/verify_strict.sh`).
  4. Introduces or modifies any `unsafe` block, FFI boundary, or concurrency primitive.
  5. Deletes existing production code, migrations, or tests.

## 2. Read-Before-Write & Zero-Guessing Protocol
- Before editing ANY file, read the target symbols, their imports, trait impls, all direct call sites, and existing tests.
- Never invent or assume file paths, crate versions, feature flags, trait methods, CLI flags, or config keys from memory. Verify them in `Cargo.toml`, `Cargo.lock`, or local source first.
- Separate verified facts from assumptions. Label any unverified detail `[UNVERIFIED]` and verify before coding.

## 3. Strict Implementation Invariants (Rust Defaults)
- **Scope Lock:** Edit ONLY lines required for the task. Zero drive-by formatting, renaming, import reordering, or unrelated refactors.
- **Zero Stubs & Fake Fallbacks:** Never ship `todo!()`, `unimplemented!()`, placeholder `unreachable!()`, `TODO`/`FIXME`, hardcoded mock data, or silent defaults (`unwrap_or_default()`, returning empty `Vec`/`None`) that mask missing logic or failures.
- **Panic-Free Production Code:** In non-test code, NEVER use `.unwrap()`, `.expect()`, `panic!()`, or unchecked indexing (`slice[i]`). Return typed `Result`/`Option` and propagate errors with actionable context.
- **Explicit Error Handling:** Never swallow `Result`/`Option` (`let _ = ...`, `.ok()` hiding real failures, empty `Err(_) => {}`).
- **`unsafe` Lock:** Forbidden unless explicitly approved at Section 1; every approved `unsafe` block MUST have a `// SAFETY:` comment proving all invariants.
- **Resource & Async Safety:** Validate all external inputs (CLI, HTTP, files, env). Avoid blocking I/O or CPU-heavy loops on async executors; bound all channels, queues, retries, and buffers.
- **Hygiene:** Leave zero temporary files, dead code, commented-out blocks, or leftover debug prints (`dbg!`, `println!`, `eprintln!`).

## 4. Test-First (TDD Red → Green) & Anti-Cheating Lock
- **Mandatory 2-Phase TDD** for every bug fix and new behavior:
  1. **RED phase:** Write or add a test reproducing the bug (or specifying the new behavior + key edge/failure cases). Run the test (e.g., `cargo test <test_name>`) and verify it **FAILS** for the expected reason.
  2. **GREEN phase:** Lock the test file (do NOT modify or weaken assertions). Edit production code until the new test and full suite pass.
- **Anti-Cheating:** Never weaken, delete, or skip (`#[ignore]`) existing tests to make a suite pass. Only update an existing test when the specification itself changed and was explicitly confirmed.
- **No Lint Suppression:** Never add `#[allow(...)]` or `#![allow(...)]` (including `clippy::*`, `dead_code`, `unused`, `warnings`) to silence compiler or clippy errors without explicit approval and a documented reason.

## 5. Anti-Thrashing Protocol (2-Strike Rule)
- Trace and state the root cause before applying a fix; no blind trial-and-error edits (especially against borrow-checker or lifetime errors).
- If 2 consecutive attempts fail to resolve the same compiler error, lint, or test failure: STOP editing immediately, revert speculative changes, report the exact error output and top root-cause hypotheses, and ask before trying a 3rd approach.

## 6. Security & Destructive Action Lock
- Never read, print, log, embed, or commit `.env`, private keys, tokens, cookies, or credentials.
- Never build shell commands (`Command::new("sh").arg("-c")`), SQL queries, or file paths via raw string formatting with untrusted input.
- Never execute destructive commands (`rm -rf`, `git reset --hard`, `git checkout -- .`, `git push --force`, `DROP TABLE`, system package installs) without explicit per-command confirmation.

## 7. Mandatory Verification & Independent Reviewer Gate
Run ALL applicable checks AFTER the FINAL edit:
- Rust Format: `cargo fmt --all -- --check`
- Rust Lint: `cargo clippy --workspace --all-targets --all-features -- -D warnings -D clippy::unwrap_used -D clippy::expect_used -D clippy::panic -D clippy::todo -D clippy::unimplemented`
- Rust Build: `cargo check --workspace --all-targets`
- Rust Tests: `cargo test --workspace --all-targets && cargo test --workspace --doc`
- Strict Diff Guard: run [verify_strict.sh](../../scripts/verify_strict.sh) (or `../../scripts/verify_strict.sh` if installed in the repo).
- Never claim a check passed unless actually executed AFTER the final edit; if blocked, report `NOT RUN` with the exact reason.
- **Writer / Reviewer Separation:** For bug fixes, core logic, `pub` API, `unsafe`, or >1 file, do NOT self-certify as final. Invoke a fresh, read-only `research` subagent (or instruct the user to open a clean review session) given ONLY the original requirement + `git diff` to hunt bugs, panics, edge cases, and rule violations.

## 8. Bundled Templates
- Full drop-in repo rule file: [AGENTS.md](../../AGENTS.md)
- Hardened Rust diff guard script: [verify_strict.sh](../../scripts/verify_strict.sh)

## 9. Mandatory Final Response Format
- **Changes:** file path + 1-line reason per file.
- **TDD Proof:** failing test command/output before fix (RED) → passing after fix (GREEN).
- **Verification:** exact commands run + actual exit status / test counts (or `NOT RUN` reason).
- **Review Status & Risks:** independent reviewer findings (or `Pending independent review`) + edge cases / open items (or `None`).
