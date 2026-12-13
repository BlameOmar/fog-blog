# Related methods and overloads

## Prefer: direct documentation, comparison as supplement

Each method states its own operation, parameters, result, and constraints. The distinction
between them appears only as supplemental context that helps callers choose:

```swift
/// Retrieves a note, or `nil` when the note does not exist or is not visible to `userID`.
///
/// Absent and invisible notes are indistinguishable by design: a caller cannot learn that an
/// invisible note exists. Use ``ownedNote(id:owner:)`` instead when the caller's ownership of
/// the note is already established and a missing note should be an error.
///
/// - Parameters:
///   - id: The identifier of the note to retrieve.
///   - userID: The user whose visibility rules filter the result.
/// - Returns: The note, or `nil` when it is absent or invisible to `userID`.
/// - Throws: An unexpected store failure other than absence or invisibility.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note? { ... }

/// Retrieves a note owned by `userID`.
///
/// Ownership is checked against the stored record; the `userID` argument alone does not
/// establish it. This method reports absence as an error rather than as `nil`, because callers
/// of this method act only on notes they own.
///
/// - Parameters:
///   - id: The identifier of the note to retrieve.
///   - userID: The user who must own the note.
/// - Returns: The owned note.
/// - Throws: `NoteStoreError.notFound` if no note has `id`, or `NoteStoreError.forbidden` if
///   the note exists but is not owned by `userID`.
func ownedNote(id: NoteID, owner userID: UserID) throws -> Note { ... }
```

Some repetition ("the identifier of the note to retrieve" appears twice) is appropriate — it
makes each declaration independently understandable.

## Avoid: definition by comparison

Each of these documents defines itself relative to another symbol. A reader of one declaration
alone cannot use it correctly, and the comparison chain (`a` in terms of `b`, `b` in terms of
`c`) hides each method's own contract:

```swift
/// Identical to ``note(id:)``, except that invisible notes are returned as `nil` instead of
/// throwing `NoteStoreError.forbidden`.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note? { ... }

/// Like ``visibleNote(id:to:)``, but for the note's owner, so visibility filtering never
/// applies.
func ownedNote(id: NoteID, owner userID: UserID) throws -> Note { ... }
```

## Identifying a specific overload symbolically

Swift's argument labels are part of a function's identity, so a symbol link written with the
full label form names exactly one overload. These are real `UnixInstant` declarations, shown
expanded into the full documentation shape — the shipped doc comments are their one-line
summaries, and the parameter, return, and cross-link details are what complete documentation
adds:

```swift
/// Returns a ``UnixInstant`` advanced by a duration.
///
/// The returned instant is independent of this one. To measure the interval between two
/// instants instead of shifting one, use ``duration(to:)``.
///
/// - Parameter duration: The `Duration` to add; it may be negative, which moves the instant
///   back.
/// - Returns: A new instant whose distance from the Unix epoch is this instant's distance plus
///   `duration`.
public func advanced(by duration: Duration) -> Self { ... }

/// Returns the duration to another ``UnixInstant``.
///
/// The result is negative when `other` precedes this instant. To shift this instant instead of
/// measuring an interval, use ``advanced(by:)``.
///
/// - Parameter other: The instant to measure toward.
/// - Returns: The signed `Duration` between this instant and `other`.
public func duration(to other: Self) -> Duration { ... }
```

Both methods share the conceptual territory of "instant plus duration", but each link —
`` `advanced(by:)` `` versus `` `duration(to:)` `` — resolves to exactly one method. Where
labels alone cannot disambiguate (same labels, different parameter types), write the link with
parameter types, e.g. `offset(by:Duration)` versus `offset(by:Seconds)`.

## Operators

Operators are documented directly like any other function, including their operand
conventions. When the same operator symbol has multiple overloads, the prose identifies the
operands:

```swift
/// Computes the duration between two instants, `lhs` minus `rhs`.
///
/// The result is positive when `lhs` follows `rhs` and negative when `lhs` precedes it. This
/// is the `UnixInstant`-minus-`UnixInstant` overload of `-`; subtracting a `Duration` from an
/// instant shifts the instant instead and is documented alongside ``advanced(by:)``.
///
/// - Parameters:
///   - lhs: The end of the measured interval.
///   - rhs: The start of the measured interval.
/// - Returns: The signed `Duration` from `rhs` to `lhs`.
public static func - (lhs: Self, rhs: Self) -> Duration { ... }
```

The prose names the overload by operand types — the fallback for the rare case where the
operator symbol alone is ambiguous — while the summary still describes the operation directly.
