# Comprehensive example: a complete note lookup boundary

One hypothetical read path across four layers — domain model and identifier, transport
representation, reader contract, and controller — showing the standards working together.
Each declaration is documented independently; links supplement, never replace, contracts.

## The domain model

```swift
/// A single note owned within a workspace, as the notes domain models it.
///
/// A note is the unit of visibility: sharing, unread state, and revision history attach to
/// the note as a whole, never to its sections. The `content` property holds the full body
/// eagerly; readers that only need metadata should carry ``NoteMetadata`` instead, which
/// large listings use to avoid loading bodies.
///
/// Instances are immutable. Every mutation the product offers — edits, sharing, moving —
/// produces a new revision rather than changing one in place, so a held ``Note`` remains
/// internally consistent regardless of later writes.
struct Note { ... }
```

Describes what the note represents, its role (the unit of visibility), a usage constraint
(eager content with a pointer to the lighter type for listings), and an invariant (immutable,
revision-per-mutation). The `NoteMetadata` mention supplies a caller decision aid, not a
redefinition of that type.

## The identifier

```swift
/// The stable identifier of a ``Note`` within the notes domain.
///
/// Note identifiers form their own domain: they are distinct from ``UserID`` and
/// ``WorkspaceID`` values, and no identifier converts to another. A note keeps its identifier
/// across edits, sharing, and workspace moves; deletion releases the value permanently and a
/// recreated note receives a new one.
///
/// On the wire, an identifier is its lowercase, hyphenated UUID form. Parsing accepts only
/// that form: uppercase text or braced variants are rejected rather than normalized, so
/// clients must not treat formatting variations as equivalent identifiers.
struct NoteID: Codable, Sendable { ... }
```

Identifier domains are distinguished explicitly, lifecycle semantics are stated, and the
accepted wire format is documented as the implementation enforces it — parsing behavior is
verified, not assumed from the UUID backing.

## A tri-state field

```swift
/// A field whose absence from a response carries meaning distinct from an empty value.
///
/// The field has three wire states: the key is omitted when the field is ``notRequested``,
/// written as `null` when it is ``none``, and written as the value when it is ``value(_:)``.
///
/// The distinction is not available from synthesized `Codable` conformance: synthesis omits a
/// `nil` optional rather than writing `null`, and decoding treats an absent key and `null`
/// identically. The containing type therefore implements `encode(to:)` and `init(from:)`
/// itself, omitting the key for ``notRequested`` and using `contains(_:)` and `decodeNil(forKey:)`
/// to tell the states apart when decoding. A value of this type can't omit its own key.
enum OptionalField<Value: Codable & Sendable>: Codable, Sendable {
    /// The field was not requested, so its key is omitted from the encoded output.
    case notRequested

    /// The field was requested and has no value, so it is encoded as `null`.
    case none

    /// The field was requested and has the associated value.
    case value(Value)
}
```

The wrapper exists because the wire contract needs a distinction the language's optional
cannot carry through synthesized coding. The documentation states which component performs the
omission, so a reader doesn't assume the enum does it alone.

## The transport representation

```swift
/// The wire representation of a ``Note`` for HTTP responses.
///
/// This is a transport type, not the domain model: its shape is a published API contract and
/// changes to it require versioning, while ``Note`` internals may change freely.
///
/// Encoding distinguishes absence two ways, and clients must read them differently. The
/// `body` field is an ``OptionalField``: its key is omitted entirely when the request did
/// not ask for content (`?include=body` absent); a request that asked and the note genuinely
/// has no body encodes `"body": null`. An absent key means "not requested," never "empty."
/// The `sharedWith` key is always present, encoding `[]` for unshared notes. Both behaviors
/// come from this type's explicit `encode(to:)` and `init(from:)`, not from synthesis.
struct NoteRepresentation: Codable { ... }
```

The boundary (transport versus domain) explains why the type exists and what its stability
means. The `Codable` behavior documents the distinction the custom coding implements — absent
key versus key decoded as `null` — because consumers must interpret them differently and
synthesis alone could not express it.

## The reader contract

```swift
/// Reads notes under the visibility rules of a specific user.
///
/// A reader answers only for the user it is given: the same note can be visible through one
/// reader and unanswerable through another. Readers never widen visibility through caching,
/// batching, or delegation — every path through an implementation applies the given user's
/// rules last.
protocol NoteReader { ... }

```

And its requirement:

```swift
/// Retrieves a note, or `nil` when the note does not exist or is not visible to `userID`.
///
/// Absent and invisible notes are indistinguishable by design: no result, timing pattern, or
/// error from a conforming reader reveals that an invisible note exists. Conforming types
/// must filter after any storage or cache access, never trust a store result that was not
/// produced under `userID`'s rules.
///
/// - Parameters:
///   - id: The identifier of the note to retrieve.
///   - userID: The user whose visibility rules govern the answer.
/// - Returns: The note, or `nil` when it is absent or invisible to `userID`.
/// - Throws: An unexpected storage failure. Absence and invisibility are results, never
///   errors.
func visibleNote(id: NoteID, to userID: UserID) throws -> Note?
```

The requirement states its own contract plus the intentional concealment, and imposes the
filter-last obligation on conformers — a constraint each witness must honor independently.
The ``CachedNoteReader`` witness restates all of this in its own doc comment (see
[caching.md](caching.md)) rather than deferring, as every declaration's independent
understandability requires.

## The controller handler

```swift
/// Retrieves the note with the given identifier for the authenticated user.
///
/// `GET /notes/:id`
///
/// Authentication completes before this handler runs; unauthenticated requests receive `401`
/// from the middleware without reaching it. The handler answers through a ``NoteReader`` for
/// the authenticated identity: both absence and invisibility map to `404`, preserving the
/// reader's concealment contract at the HTTP boundary, and a visible note is encoded as
/// ``NoteRepresentation`` with `200`.
///
/// - Parameter id: The note identifier from the `id` path component, in the wire form
///   ``NoteID`` accepts; malformed identifiers fail route decoding with `400` before this
///   method runs.
/// - Returns: The note representation for the authenticated user.
/// - Throws: Unexpected storage failures for the error mapper to answer; absence and
///   invisibility are the `404` above, never thrown.
func note(id: NoteID) async throws -> NoteRepresentation { ... }
```

Each status code sits at its true layer — `401` and `400` before the handler (framework),
`404` and `200` as mapped outcomes of the reader's contract — and the handler document
explains how the concealment contract survives the boundary without redefining the reader,
the representation, or the identifier.

## What holds the boundary together

- Every declaration describes itself first; references appear only to aid a caller decision
  or locate further detail.
- The concealment contract is stated consistently at reader and handler, each in its own
  words, and neither borrows the other's documentation.
- Deviations and distinctions callers must know — absent versus `null`, absent versus
  invisible, timeout versus cancellation — are named at every layer where they occur.
- No document claims more than its layer establishes: the handler does not imply persistence
  beyond the store, the reader does not imply delivery, the identifier does not imply
  conversion to other domains.
