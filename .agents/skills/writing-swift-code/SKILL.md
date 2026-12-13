---
name: writing-swift-code
description: Use when designing, writing, or reviewing Swift code (types, protocols, functions, error handling, concurrency, performance, data structures, and service boundaries). Covers Swift 6 strict concurrency/safety, type-system invariants, error handling (typed vs untyped throws, LocalizedError, fail-fast vs accumulation), isolation and Sendable hygiene, ownership/zero-copy spans and containers (InlineArray, UniqueArray, Span, ~Copyable), standard ecosystem/crypto/observability/configuration libraries, string/DSL construction, and clean domain/persistence/HTTP boundaries.
---

# Writing Swift Code

Write Swift code that encodes invariants in the type system, keeps concurrency and isolation compiler-checked, and maintains clean boundaries between domain logic, persistence, and transport layers.

## Applying This Skill in a Project

Inspect the project's configuration before writing code—especially `.swift-version`, `Package.swift` (language mode and upcoming features), `.swift-format`, and `.editorconfig`. Follow the project's configured flags and conventions whenever they are stricter or more specific than these defaults.

Expect Swift 6 strict concurrency and strict memory safety. Check whether upcoming features such as `ApproachableConcurrency` (which enables `NonisolatedNonsendingByDefault` along with the other approachable-concurrency features), `ExistentialAny`, `InternalImportsByDefault`, and `MemberImportVisibility` are enabled in `Package.swift`, and write imports, existentials (`any Protocol`), and `async` isolation modifiers accordingly.

## 1. Type-System Invariants and Domain Modeling

- **Encode invariants in types:** Prefer strong types (dedicated structs, enums, raw-identifier wrappers, non-optional fields) over runtime checks (`precondition(_:_:)`, `preconditionFailure(_:)`) or comments warning callers.
- **Make invalid states unrepresentable:** Model mutually exclusive outcomes as closed `enum`s rather than structs pairing optional results with error arrays (where both `(nil, [])` and `(.some, [e])` are representable). Model context-specific inputs (such as per-file-kind directives) as distinct enums validated once against static allowlists so downstream callers never duplicate validation.
- **No forced operations:** Never use force-unwraps (`!`) or force-try (`try!`). Handle optionals and errors explicitly.
- **Distinguish domains and states:**
  - Give distinct identifier domains distinct types (e.g., `UserID` vs. `PostID`) instead of sharing raw `String` or `Int64`.
  - Distinguish absent, unknown, unavailable, and empty values cleanly rather than collapsing distinct states into a single sentinel.
  - Keep temporal types explicit: distinguish monotonic clocks/durations from wall-clock instants and calendar dates, and make units explicit (`Duration`, named seconds/milliseconds).
- **Separate layer models:** Keep domain models, persistence/database records, and wire/transport `Codable` DTOs separate when their invariants or formats differ.
  - Synthesized `Codable` treats omitted keys and explicit `null` identically for optional properties; use custom `Coding` / wrapper types when a wire format must distinguish absent from `null`.
- **Keep visibility minimal:** Keep internal types `internal` (the default, especially with `InternalImportsByDefault`). Never widen types to `package` or `public` solely for testability—use `@testable import` in tests instead.

## 2. Error Handling

- **Throw instead of trapping:** Prefer throwing errors over calling `fatalError(_:)`, and prefer type-system invariants over `precondition(_:_:)` / `preconditionFailure(_:)`.
- **Typed vs. untyped throws:**
  - Use typed throws (`throws(MyError)`) for functions that do **not** perform I/O and have a closed, caller-actionable error domain.
  - Use untyped `throws` at I/O, persistence, or external dependency boundaries so callers are not coupled to every incidental underlying failure.
- **Accumulate vs. fail fast on validation errors:** Choose based on the surface:
  - In CLI tools, generally accumulate and report all independent errors together rather than aborting on the first failure.
  - In web services, abort early on client errors—except on resource-creation endpoints (and similar form-submission flows), where returning all independent validation errors lets the caller fix everything before resubmitting.
- **User-facing errors:** Conform custom error types to `LocalizedError` when errors may be presented to users.
- **Explicit failure disposition:**
  - Propagate unexpected failures rather than catching and silently swallowing them.
  - When intentionally converting a specific error (for example, turning `notFound` or `forbidden` into `nil` to conceal resource existence), handle only that exact case and rethrow unexpected errors.
- **External call failures:** Treat cancellation (`CancellationError`), timeouts (remote outcome unknown; work may still be in flight), and safe idempotent retries as distinct cases.

## 3. Concurrency, Isolation, and Ownership

- **Compiler-checked safety:** Use actors, isolation annotations, `Sendable`, and `sending` so the compiler enforces concurrency safety. Never rely on undocumented caller-side executor discipline ("must be called on queue X").
- **Suspend, never block:** `async` functions must suspend rather than blocking the calling thread while awaiting work.
- **Parallelize independent work in testable units:** Keep command `run()` methods and entry points thin; move batch I/O or parsing into dedicated testable functions using bounded structured concurrency (`withTaskGroup` with a concurrency limit) rather than sequential loops.
- **Intentional isolation modifiers:**
  - With `ApproachableConcurrency` (which enables `NonisolatedNonsendingByDefault`), or an explicit `nonisolated(nonsending)` modifier, nonisolated `async` functions inherit the caller's isolation.
  - Use `@concurrent` only when work should run on the global concurrent executor; ensure arguments and results are `Sendable` or `sending`.
- **Synchronization invariants:** Avoid `@unchecked Sendable`. When wrapping locks or non-Swift synchronization, document and enforce the exact invariant protecting mutable state.
- **Context across task boundaries:** Pass caller identity, tenant/workspace scope, and required context explicitly across concurrent or background task boundaries rather than assuming ambient `TaskLocal` or thread-local values survive detached execution.
- **Streams (`AsyncSequence`):** Design and document predictable lifecycle semantics—when work starts (creation vs. first iteration), single-use vs. replay behavior, ordering guarantees, and how errors terminate iteration.

## 4. Service, Persistence, and HTTP Boundaries

- **Short transactions:** Keep database transactions and connection claims brief; never hold a database connection open across external HTTP requests, mail delivery, or heavy CPU work.
- **Atomic commit vs. side effects:** Separate authoritative state commits from asynchronous follow-up work (cache invalidation, background jobs, outbound webhooks) so failure semantics remain clear.
- **Server-side authorization:** Enforce authentication, ownership, and permissions on the server. Never trust caller-supplied resource identifiers as proof of ownership or treat hidden client UI controls as access control.
- **Thin transport handlers:** Keep HTTP handlers focused on request decoding, auth/input checks, calling domain/service operations, and mapping results/errors to HTTP responses.
- **Standard cloud service configuration and observability:** Cloud services are expected to use `swift-configuration` for configuration and the standard Swift observability libraries (`swift-log`, `swift-metrics`, and `swift-distributed-tracing`) rather than ad-hoc environment/logging wrappers or omitting observability.

## 5. Performance, Data Structures, and Algorithms

- **Data-structure choice:** Pick the container whose semantics and complexity match the access pattern, and always prefer standard library types over package equivalents when the active Swift toolchain provides them.
  - Do not use `ContiguousArray` (Objective-C bridging only exists on Darwin platforms; prefer `Array`, `InlineArray`, or `UniqueArray`).
  - Use `InlineArray` for small fixed-size buffers, tables, and allowlists, and the standard library's noncopyable `UniqueArray` when storing `~Copyable` elements or requiring unique ownership without copy-on-write.
  - Reach for `swift-collections` when the standard library lacks the needed container: `Collections` for copy-on-write structures (`Deque`, `OrderedDictionary`, `OrderedSet`, `Heap`), and `BasicContainers` for `~Copyable` containers not yet promoted to the standard library (such as `RigidArray`).
- **Cache-local storage:** Keep logically grouped elements contiguous in memory rather than splitting them across separate stored properties (such as separate `first` and `rest` fields) or scattering avoidable heap allocations.
- **Flexible container initializers:** Accept generic `Sequence` and `Span` inputs (with optional `capacity`) instead of hardcoding concrete `[Element]` parameters on custom containers.
- **Zero-copy and precise ownership:** Avoid unnecessary copies, allocations, and redundant passes—use borrowed views (`Span`, `UTF8Span`, `RawSpan`), explicit ownership modifiers (`borrowing`, `consuming`), `~Copyable` types, and streaming APIs where lifetimes and ownership are clear.
- **Prefer standard algorithm packages:** Use `swift-algorithms` (`chunked(on:)`, `adjacentPairs()`, `chain`, `trimming(while:)`) and `swift-async-algorithms` instead of hand-rolled loops. Note that while `swift-async-algorithms` multi-stream combinators (`merge`, `combineLatest`, `zip`) iterate their input sequences concurrently, per-element `AsyncSequence` transforms process one element at a time—use bounded `withTaskGroup` / `withThrowingTaskGroup` when per-element async work must run in parallel.

## 6. Dependencies and Ecosystem Libraries

- **Never hand-roll cryptographic primitives:** Always use audited cryptographic libraries (`swift-crypto`, or a wrapped C/Rust library when Swift packages lack an algorithm such as Argon2).
- **Prefer standard library and established ecosystem libraries:** Always prefer standard library modules when available—such as `Synchronization` (`Atomic`, `Mutex`) instead of `swift-atomics` (use `swift-atomics` only for older deployment targets or specialized primitives absent from `Synchronization`, such as `AtomicReference` or `DoubleWord`). Beyond the standard library, reach for established Swift ecosystem packages—such as `swift-argument-parser`, `swift-numerics`, and `swift-http-types` (alongside the collection/algorithm packages in Section 5 and configuration/observability libraries in Section 4)—rather than maintaining custom primitives or manual parsing code.

## 7. API Clarity and Code Hygiene

- **Swift API Design Guidelines:**
  - Give types and non-boolean properties noun-focused names; begin boolean property names with `is` / `has` / `can` (with doc summaries starting with "Whether…").
  - Give functions and initializers action-oriented names and clear argument labels that read cleanly at call sites.
- **Focused files:** Split distinct responsibilities (models, diagnostics, parsers, builders, renderers) into separate files rather than accumulating unrelated types in one file.
- **String and nested-structure construction:** Prefer multiline string literals, string interpolation, `FormatStyle` / `.formatted(...)`, and raw string literals (`#"..."#`, `#"""..."""#`) over repeated `+=` concatenation, manual backslash escaping, and `CVarArg`-based `String(format:)` (which has unchecked format-specifier memory-safety hazards and triggers `.strictMemorySafety()` diagnostics). For large strings or nested data types, consider custom `StringInterpolation` and/or `@resultBuilder` DSLs (for example, a custom HTML string type with auto-escaping interpolation wrapped in a result-builder DSL).
- **Control flow & structure:** Prefer early exits (`guard`) over deep nesting, one variable declaration per line, ordered imports, and trailing commas in multiline expressions.
- **Comments:** Use `///` for doc comments and `//` for implementation-local rationale; never use block comments (`/* */` or `/** */`).

## Related Skills

- **Documentation comments:** `swift-technical-documentation`
- **Formatting and linting:** `linting-and-formatting`
- **Tests:** `writing-tests` and `running-tests`
