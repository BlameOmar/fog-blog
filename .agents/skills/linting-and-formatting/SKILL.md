---
name: linting-and-formatting
description: Use when formatting or linting Swift code, checking swift-format rules, or verifying code style before completing work or committing. Covers swift format, swift format lint, .swift-format, and .editorconfig conventions.
---

# Linting and Formatting

Formatting and linting are enforced by `swift-format` using `.swift-format`, alongside editor settings in `.editorconfig`.

All code must pass formatting and linting with zero diagnostics before work is considered complete or committed.

## Commands

Auto-format Swift sources, tests, and the package manifest:

```sh
swift format --recursive --in-place Sources Tests Package.swift
```

Lint (must produce no diagnostics):

```sh
swift format lint --recursive --strict Sources Tests Package.swift
```

## Key Enforced Conventions

- 4-space indentation, 120-character line length.
- No force-unwraps (`NeverForceUnwrap`) and no force-try (`NeverUseForceTry`).
- Documentation comments (`///`) required on all public declarations; no block comments (`/* */`).
- Ordered imports, one variable declaration per line, and early exits (`UseEarlyExits`) preferred.
- Trailing commas required in multiline expressions.
