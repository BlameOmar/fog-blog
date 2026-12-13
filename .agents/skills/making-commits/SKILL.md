---
name: making-commits
description: Use when preparing, verifying, or authoring git commits and commit messages. Covers pre-commit formatting and test checks, subject/body structure, line-wrapping rules, and required alphabetical git trailers (Change-type, Issue).
---

# Making Commits

Follow this checklist and message format whenever creating a git commit.

## 1. Pre-Commit Checks

Before committing:

- Ensure all changed files are formatted and pass the project's formatter/linter checks.
- Ensure the relevant test suite passes.

## 2. Commit Message Structure

A commit message has three sections, each separated by a single blank line:

```text
<subject line>

<message body>

<trailers>
```

### Subject Line

- Write a concise, imperative English sentence.
- Start with a capital letter.
- Keep it to 50 characters or fewer when possible.
- Do not end with a period.

### Message Body

- Use proper English; split into multiple paragraphs when helpful.
- Limit lines to 72 characters.
  - **Exception:** place long URLs on their own line with no maximum line length.
- Explain **what** changed and **why**, not **how**:
  - List new or changed features; prefix breaking changes with `Breaking Change:`.
  - List bug fixes, if any.

### Trailers

- Sort trailers alphabetically by key.
- Capitalize the first letter of every trailer key.
- Never use spaces in trailer keys (use hyphens to separate words).
- Include **exactly one** `Change-type` trailer using one of the values below.
- Include **at least one** `Issue` trailer with the issue URL whenever the commit fixes a bug.

#### Allowed `Change-type` Values

| Type       | Description |
|------------|-------------|
| `feature`  | Adds new features. |
| `fix`      | Fixes a bug without adding new features. |
| `refactor` | Restructures code without changing observed behavior. |
| `test`     | Adds or modifies tests without changing production code. |
| `docs`     | Adds or modifies documentation without changing code. |
| `tooling`  | Adds or modifies developer tooling or configuration. |
| `build`    | Modifies the build system or package manifest. |
| `ci`       | Modifies CI/CD configuration. |

## 3. Example

```text
Add MVP of notes tool

Implement the initial notes tool feature set:

* Create and list notes from the CLI
* Persist notes in local storage

Change-type: feature
Issue: https://github.com/example/repo/issues/123
```
