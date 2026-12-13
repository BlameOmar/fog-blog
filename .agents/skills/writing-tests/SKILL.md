---
name: writing-tests
description: Use when authoring, structuring, or reviewing Swift tests. Covers universal Swift Testing rules (parallelism, naming, parametrization, tags, bug links) separated from unit, integration, and end-to-end test specifics (internal imports, temp fixtures, environment overrides, boundary tags).
---

# Writing Tests

All new code must be accompanied by tests. Follow the universal rules for every test, plus the scope-specific rules for the layer being tested.

## 1. Universal Rules (All Tests)

These requirements apply equally to unit, integration, and end-to-end tests:

- **Framework:** Use **Swift Testing** (`import Testing`).
- **Parallelism:** Design every test to run in parallel. Never use the `.serialized` trait.
- **Naming:** Use backticks for expressive test function names.
- **Context:** Add documentation comments (`///`) when important details or invariants are not obvious from the test name.
- **Parametrization:** Parametrize tests instead of calling `#expect` inside a loop.
- **Issue links:** Associate regression and issue-specific tests with their GitHub issue via `.bug("...")`.
- **Tags:** Define custom tags in `Tag+Extensions.swift` inside each test target that needs them, and apply all relevant tags with `.tags(...)`.
  - Use `.regression` for regression tests linked to issues.
  - Add feature- or domain-specific tags as needed.

```swift
/// Regression test for an atypical workspace state.
///
/// Verifies handling when staged changes conflict with an unexpected ref state.
@Test(.bug("https://github.com/example/repo/issues/123"), .tags(.regression))
func `verify that atypical workspace state is handled`() {
    // ...
}
```

## 2. Scope-Specific Guidelines

### Unit Tests

- Access internal types via `@testable import` rather than marking types `package` or `public` solely for testability.
- Keep unit tests self-contained in memory without reading or writing on-disk state or mutating environment variables.

### Integration Tests

- Exercise real subsystem boundaries (such as persistence/database layers or on-disk storage) and tag them accordingly (for example, `.db` for database-layer tests).
- Use temporary directories/files for any test that reads or writes on-disk state (such as a SQLite database file), and clean them up after each test so parallel execution stays isolated.
- Use helper functions to set up and tear down environment variable overrides safely.

### End-to-End Tests

- Exercise full external entry points (such as CLI argument parsing and output, tagged `.cli`, or end-to-end service flows) through their public/user-facing interfaces rather than internal types.
- Isolate temporary working directories, fixture files, and environment variable overrides per test invocation, and clean up on teardown so tests remain safe to run in parallel without `.serialized`.
