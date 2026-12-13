# Concurrency and identity

## Suspension is verified, not inferred

**Prefer:**

```swift
/// Imports notes from a local directory and returns once the import completes.
///
/// The scan suspends the caller's task while file reads are in flight; the calling thread is
/// not held. A successful return means every imported note is stored; cache invalidation for
/// them may still be pending, because invalidation runs after the transaction commits.
///
/// - Parameter directory: A readable directory of single-note files; a missing directory
///   throws immediately, while an unreadable file skips that note and counts toward the
///   partial-result report.
/// - Returns: The import report, including skipped files.
/// - Throws: An access error if `directory` is missing; unreadable files are skipped, not
///   thrown.
func importNotes(from directory: URL) async throws -> ImportReport { ... }
```

**Avoid:**

```swift
/// Non-blocking import of notes from a local directory.
///
/// Because this method is `async`, callers on any executor can await it without holding a
/// thread.
func importNotes(from directory: URL) async throws -> ImportReport { ... }
```

The preferred version states suspension as a verified property of the implementation,
alongside what completion establishes. The avoided version infers thread behavior from the
`async` keyword: suspension is what the keyword permits, not what it guarantees, and claims
like "non-blocking" must be earned from the implementation. An implementation that truly
blocks the calling thread is not documented either — it is a defect to flag, not a contract to
launder.

## Timeout versus cancellation

```swift
/// Waits for a published note change to reach at least one subscriber.
///
/// A successful return means one delivery was observed; it says nothing about the other
/// subscribers. If no delivery is observed by `deadline`, this method throws
/// `TimeoutError` — and the change may still be in flight, so a timeout leaves the outcome
/// unknown, not undelivered.
///
/// Cancellation is a different failure: cancelling the caller's task ends the wait without
/// touching the already-published change. Cancellation never rolls back external writes.
///
/// - Parameters:
///   - change: The change whose publication is awaited; it must already have been published
///     through ``publish(_:)``.
///   - deadline: The instant after which waiting stops; compared against ``UnixClocks/system``
///     wall-clock time, so an NTP adjustment can lengthen or shorten the effective wait.
/// - Throws: `TimeoutError` if no delivery occurs by `deadline`. Propagates cancellation as
///   `CancellationError`.
func waitForDelivery(of change: NoteChange, by deadline: UnixInstant) async throws { ... }
```

Timeout and cancellation are general concurrency guidance rather than Swift-specific
mechanics — they belong to "General concurrency guidance" in the skill, not the Swift-specific
subsection — and they get separate paragraphs because their consequences differ: one leaves an
unknown remote outcome, the other leaves the remote work running untouched.

## AsyncSequence consumption semantics

```swift
/// A stream of note change events visible to the user it was created for.
///
/// Creating the stream does not subscribe; delivery begins when a consumer starts iterating,
/// and buffered events published before that point are delivered from creation forward.
/// Iterating a second time does not repeat delivery — a consumed stream yields nothing
/// further.
///
/// Events arrive in publication order per note, with no ordering across notes. Duplicates are
/// possible: delivery is at-least-once, so consumers must apply changes idempotently by
/// revision. A store failure reaches the consumer as a thrown iteration error and ends that
/// iteration; the publisher is unaffected.
struct AsyncNoteChangeStream: AsyncSequence { ... }
```

Every claim answers a caller question the type signature cannot: when work starts, whether
iteration repeats it, what ordering and duplicates mean, and which errors reach the consumer.

## Identity passed explicitly across a task boundary

**Prefer:**

```swift
/// Detaches a task that exports the authenticated user's notes and returns immediately.
///
/// The authenticated identity is captured on the calling side and passed into the task as an
/// explicit `ExportActor`, because detached tasks do not inherit task-local values —
/// reading `currentAuthenticatedUser` inside the task would be a scope violation, not the
/// user's identity. Authorization inside the task runs against the snapshot actor, so a
/// permission change after this call does not affect the in-flight export.
///
/// - Returns: The caller-owned task handle; return does not mean any note was exported.
///   Cancelling the caller's own task does not cancel the export, because the task is
///   detached; cancel the returned handle instead. Cancelling it stops the export before its
///   next store read, but notes stored before cancellation stay stored.
func exportAllNotesDetached() -> Task<ExportReport, Never> { ... }
```

**Avoid:**

```swift
/// Exports the user's notes in the background.
///
/// Uses `currentAuthenticatedUser` inside the detached task to authorize each exported note.
func exportAllNotesDetached() -> Task<ExportReport, Never> { ... }
```

The avoided version relies on ambient identity inside the detached task — the easy-to-miss
pitfall, since detached tasks do not inherit task-local values. The preferred version states
whose identity governs the work and why it must cross the boundary explicitly, refuses to
treat the identity argument as proof that authorization is correct beyond the snapshot
semantics, and separates "returned the handle" from "performed the work" and cancellation
from rollback.

## Isolation requirements and consequences callers experience

```swift
/// Loads the workspace's note list and applies it to the presented state.
///
/// Runs on the main actor, as the enclosing view model is main-actor isolated; Swift's
/// isolation checking already enforces that requirement at call sites, so this document
/// informs rather than polices. The store read suspends and does not hold the main thread
/// while in flight; applying the result is ordered against other main-actor work, so a slow
/// load delays the UI updates queued behind it.
///
/// - Parameter workspace: The workspace whose notes to load.
@MainActor func loadNotes(for workspace: WorkspaceID) async { ... }
```

The isolation requirement is stated as a fact the compiler already enforces, and the stated
consequences are ones callers genuinely experience: no thread held during suspension, and
ordering against queued main-actor work. Nothing asks callers to keep an executor in line to
preserve correctness — where an API's correctness depends on such discipline, the requirement
sits outside the reach of Swift's isolation and `Sendable` checking, and that belongs in
review findings, not in documentation.

## Isolation inheritance and ownership

These examples assume a project built with `ApproachableConcurrency` (which enables
`NonisolatedNonsendingByDefault`) or `NonisolatedNonsendingByDefault` directly; without it, the
first function would run on the concurrent executor and its documentation would say so.

```swift
/// Renders a note's body as display text.
///
/// Runs with the caller's isolation: the caller's actor when the caller has one, the
/// concurrent executor otherwise. A non-`Sendable` `RenderContext` is safe to pass from an
/// actor-isolated caller, because it never leaves that actor. The call may suspend while
/// fonts load, and other work on the caller's actor can run during that suspension.
///
/// - Parameters:
///   - note: The note whose body is rendered.
///   - context: The caller's rendering state, which is read but not retained.
/// - Returns: The rendered text; empty if the note has no body.
func render(_ note: Note, in context: RenderContext) async -> String { ... }
```

```swift
/// Parses an uploaded archive into notes on the concurrent executor.
///
/// Runs off the caller's actor so that a large parse doesn't occupy it. The archive is
/// transferred, not shared: the caller can't use `archive` after this call, and the returned
/// result is free of any isolation the parser used.
///
/// - Parameter archive: The uploaded archive. Ownership transfers to this function.
/// - Returns: The parse result, holding the notes found, in archive order.
/// - Throws: ``ArchiveError`` if the archive is truncated or contains an unsupported entry.
@concurrent func parse(_ archive: sending Archive) async throws(ArchiveError) -> sending ParseResult { ... }
```

```swift
/// A cache of rendered note previews shared across tasks.
///
/// The cache is `@unchecked Sendable` because every access to `entries` holds `lock`; no
/// reference to `entries` escapes a locked region, so concurrent callers observe a consistent
/// dictionary. Lookups don't suspend and don't wait on I/O.
final class PreviewCache: @unchecked Sendable { ... }
```

**Avoid:**

```swift
/// A cache of rendered note previews. Thread-safe.
final class PreviewCache: @unchecked Sendable { ... }
```

The first example states inheritance as a compiler-enforced contract and the consequence it
removes: for an actor-isolated caller, no `Sendable` requirement on the context. The second
states the executor change, the ownership transfer, and the concrete error type with its
conditions. The `@unchecked Sendable` documentation names the invariant that makes the
conformance safe; "thread-safe" alone is an assertion callers can't evaluate, and an unchecked
conformance with no stated invariant is a defect to flag.
