# Functions and initializers

## Fully documented function

Every parameter, the return value, and caller-relevant errors are documented with their
conditions. Descriptions explain meaning and constraints, not merely types.

```swift
/// Deletes a note and its revision history.
///
/// The deletion completes only when this call returns without throwing; a thrown error leaves
/// the note either unchanged or fully deleted, never partially deleted.
///
/// - Parameters:
///   - id: The identifier of the note to delete.
///   - revision: The revision the caller observed, used for optimistic concurrency. The delete
///     fails when the note's current revision differs.
/// - Throws: `NoteStoreError.notFound` if no note has `id`. Throws
///   `NoteStoreError.revisionMismatch` if the note exists at a revision other than `revision`.
func deleteNote(id: NoteID, expectingRevision revision: Int64) async throws {
    ...
}
```

The summary begins with an action ("Deletes"), the precondition of `revision` is explained
where the parameter is documented, and each error names the condition that causes it.

## Return values explain semantics

```swift
/// Creates a new clock instance with a time offset.
///
/// - Parameter duration: The `Duration` to add to the current clock's time.
/// - Returns: A new ``OffsetUnixClock`` that wraps the current clock instance, adjusted by
///   the specified `duration`.
public func offset(by duration: Duration) -> OffsetUnixClock<Self> { ... }
```

The `- Returns:` description explains what the returned value wraps and how it is adjusted —
it does not merely repeat the type name. This is real documentation from `UnixClock`'s
`offset(by:)`.

## Verbosity and filler

**Prefer:**

```swift
/// Publishes a note change event to the `notes.changes` topic.
```

**Avoid:**

```swift
/// This function does a publish of the note change to subscribers.
```

Start directly with the action; the avoided version opens with filler ("This function does…")
and omits the literal topic name the contract depends on. Single backticks mark that topic
name, which is part of the contract callers rely on.

## Errors: propagated versus converted

Do not describe an error as thrown when the implementation catches it and produces a fallback.
Document what callers actually observe.

**Prefer:**

```swift
/// Retrieves a note, or `nil` when the note does not exist or is not visible to `userID`.
///
/// The store's `forbidden` error is converted to `nil` rather than propagated, so that
/// invisible notes are indistinguishable from absent ones. Only unexpected store failures
/// reach the caller.
///
/// - Parameters:
///   - id: The identifier of the note to retrieve.
///   - userID: The user whose visibility rules filter the result.
/// - Returns: The note, or `nil` when it is absent or invisible to `userID`.
/// - Throws: An unexpected `NoteStoreError` other than `notFound` or `forbidden`.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note? { ... }
```

**Avoid:**

```swift
/// Retrieves a note.
///
/// - Throws: `NoteStoreError.notFound`, `NoteStoreError.forbidden`, or any error from the
///   underlying database.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note? { ... }
```

The avoided version invents an error inventory callers cannot act on and hides the conversion
that actually defines the contract. The preferred version states exactly which failures
propagate and what the fallback represents.

## Preconditions

Use `- Precondition:` when the caller must uphold an invariant, and say what happens when it
is violated. This is real documentation from `UnixInstant`'s `Date` interoperability
initializer:

```swift
/// Creates an instant from a `Date`, for interoperating with APIs that still use `Date`.
///
/// Since `Date` itself stores time as a `Double`, this conversion is limited by whatever
/// precision `date` already carries — it can't recover precision `Date` never had.
///
/// - Precondition: `date` must be within roughly 290 billion years of the Unix epoch, i.e.
///   its whole-second interval must fit in an `Int64`. `Date` can represent farther instants,
///   since its interval is a `Double`; converting such a `date` traps.
public init(_ date: Date) { ... }
```

The interoperability purpose is stated, the precision limitation is explained as a property of
the conversion itself, and the precondition names both the invariant and its consequence.

## Asynchronous completion

Distinguishing awaited work, a returned handle, and detached work — three dispositions, each
documented to match:

```swift
/// Publishes a note change event and waits for the broker's acknowledgement.
///
/// Successful return means the broker accepted the event for delivery; it does not mean any
/// subscriber has received it. If the call is cancelled before acknowledgement, the event may
/// or may not have been published — the outcome is unknown, and republishing can duplicate the
/// event.
///
/// - Throws: ``BrokerError`` when publication or acknowledgement fails; a call cancelled
///   before acknowledgement propagates `CancellationError`.
func publish(_ change: NoteChange) async throws { ... }
```

```swift
/// Returns a stream of note change events for the caller's visible notes.
///
/// Returning the stream does not start delivery; events begin flowing when a consumer
/// iterates it. See ``AsyncNoteChangeStream`` for consumption semantics.
///
/// - Returns: A stream the caller owns; cancelling the caller's task closes the stream.
func noteChanges(visibleTo userID: UserID) -> AsyncNoteChangeStream { ... }
```

```swift
/// Detaches a task that publishes a note change event and returns immediately.
///
/// Return does not mean the event was published or will be; the detached task's outcome is
/// not observable through this call. Cancellation of the caller's task does not cancel the
/// detached task.
func publishDetached(_ change: NoteChange) -> Task<Void, Never> { ... }
```

Each document answers the same caller questions — what does success mean, when does work
start, what does cancellation do — and each answer differs, so each is stated directly.
