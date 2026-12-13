# Caching

## Type: authoritative versus cached state

```swift
/// A note reader that fronts a ``NoteStore`` with a short-lived in-memory cache.
///
/// The wrapped store remains the authoritative source; cached entries are read-only copies
/// that expire after 5 minutes. A read served from the cache can therefore return content
/// at most 5 minutes older than the stored revision. Writes pass through to the store and
/// invalidate the affected key before returning. Cache failures never affect a read: any
/// cache error degrades to a store read rather than propagating.
struct CachedNoteReader: NoteReader { ... }
```

The document establishes which state is authoritative, how stale cached reads can be, what
writes establish, and that cache faults degrade — each a fact callers need, none of which
reproduces cache internals.

## Distinguishing a miss from a cached negative

**Prefer:**

```swift
/// Retrieves a note's cached copy, distinguishing absence in the cache from a cached
/// negative result.
///
/// A `.miss` means no entry exists — the caller must consult the ``NoteStore``. A
/// `.notFound` is a cached confirmation that the store reported the note absent; consulting
/// the store again for this key is unnecessary until the entry expires or is invalidated.
///
/// - Parameter id: The note identifier, which forms the cache key directly. Keys are not
///   workspace-scoped, so a key cached by one workspace's read is visible to reads from
///   others; see ``CachedNoteReader`` for the isolation consequences.
/// - Returns: The cached copy, the cached negative result, or an indication that no entry
///   exists.
func cachedNote(id: NoteID) -> CacheLookup<Note> { ... }
```

**Avoid:**

```swift
/// Looks up a note in the cache, returning a negative result when the note is not cached.
///
/// - Parameter id: The note identifier.
/// - Returns: The cached note, or a negative result when the cache holds no copy.
func cachedNote(id: NoteID) -> CacheLookup<Note> { ... }
```

The implementation distinguishes the two states, so the documentation must too. The avoided
version folds `.miss` and `.notFound` into one "not cached" outcome, which hides the
guarantee that makes a negative cache worth having — a cached `.notFound` lets the caller skip
the store read. Left with one flattened outcome, callers must re-hit the store for notes that
do not exist, the exact stampede the negative cache prevents. The key structure is documented
because correctness and isolation depend on it.

## Witness with its own doc comment

Every public declaration needs its own doc comment — DocC won't flag the omission, it just
synthesizes a placeholder summary — so a witness satisfying a documented protocol requirement
is no exception. The witness restates the contract and calls out what the cache adds — it
does not defer to the requirement:

```swift
/// Retrieves a note, or `nil` when the note does not exist or is not visible to `userID`.
///
/// Satisfies ``NoteReader/visibleNote(id:to:)``. Visibility filtering runs after the cache
/// lookup, so a copy cached for another user can serve the storage read, but it is filtered
/// again against `userID` before being returned — cached copies do not widen visibility.
/// Absent and invisible notes are indistinguishable, as the requirement establishes.
///
/// - Parameters:
///   - id: The identifier of the note to retrieve.
///   - userID: The user whose visibility rules filter the result.
/// - Returns: The note, or `nil` when it is absent or invisible to `userID`.
/// - Throws: An unexpected store failure; cache failures are absorbed and degrade to a store
///   read.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note? { ... }
```

The restated contract matches the requirement (no contradiction), and the added paragraphs
cover what only this implementation has: cache-read filtering semantics and absorbed cache
faults.

## Partial completion across cache and store

```swift
/// Stores a note and invalidates its cache entry.
///
/// The store write and the cache invalidation are not atomic. If invalidation fails after the
/// store write succeeds, the write stands and this method throws — callers observing the
/// error must assume the note is stored while a stale cache entry may persist until its 5
/// minute expiry.
///
/// - Parameter note: The note to store, whose revision must already be assigned by the store.
/// - Throws: `CacheError.invalidationFailed` if the store write succeeded but the cache entry
///   could not be removed.
func store(_ note: Note) async throws { ... }
```

When multiple writes are not atomic, partial completion is part of the contract and must be
stated — including what the caller should assume after each kind of failure.
