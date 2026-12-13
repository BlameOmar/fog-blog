# HTTP controllers and handlers

## Controller type documentation

The class summary describes the resource and the controller's responsibility at the HTTP
boundary. Endpoint behavior stays on the handlers:

```swift
/// Serves note reads and writes for authenticated users.
///
/// This controller is the HTTP boundary for the notes domain: it decodes requests, invokes
/// ``NoteStore`` and ``NoteReader``, and maps domain errors to status codes. Authorization is
/// enforced per request by the authentication middleware before any handler runs; handlers
/// receive the authenticated identity rather than establishing it.
struct NotesController { ... }
```

The summary states what the controller exposes and what it owns at the boundary. The
authorization note explains where identity comes from — a fact handlers depend on — without
listing every collaborator or narrating route registration.

## Handler: distinguishing three failure layers

A caller-visible error, a mapped status code, and a framework failure before the handler runs
are three different things. Document each at the layer where it occurs:

```swift
/// Retrieves the note with the given identifier for the authenticated user.
///
/// `GET /notes/:id`
///
/// The handler runs only after authentication has succeeded; an unauthenticated request
/// receives `401` from the middleware without reaching this method. The authenticated user's
/// identity governs visibility: a note that exists but is not visible to that user is
/// answered with `404`, the same response as a genuinely absent note, so the endpoint does
/// not reveal that invisible notes exist.
///
/// - Parameter id: The note identifier from the `id` path component. Identifiers are opaque;
///   a syntactically valid identifier that has never been issued is answered the same way as
///   any other missing note.
/// - Returns: The note representation for the authenticated user, with `200`.
/// - Throws: Unexpected store failures, which the controller's error mapping answers with a
///   server error; absence and invisibility are not thrown — they are the `404` responses
///   above.
func note(id: NoteID) async throws -> NoteRepresentation { ... }
```

What this document gets right:

- The route appears because it identifies the contract, not because attributes were translated
  into prose.
- The `401` is attributed to the middleware and placed *before* the handler — it is not
  described as an error this method throws.
- The `404` is attributed to the reader's concealment contract — absence and invisibility are
  results rather than thrown errors, both mapped to `404` — and its concealment purpose is
  explained as part of the contract.
- Nothing claims that successful return implies downstream persistence beyond what the store
  contract establishes.

## Handler: thrown errors and their mapped statuses

```swift
/// Replaces the content of an owned note at the revision the caller observed.
///
/// `PATCH /notes/:id`
///
/// The request body must carry `expectedRevision`; a body without it fails request decoding
/// with `400` before this method runs. On success the stored revision is incremented and the
/// updated representation is returned with `200`. A concurrent write that lands first leaves
/// the caller's revision stale: this method throws `NoteStoreError.revisionMismatch`, which
/// the error mapper answers with `409`.
///
/// - Parameters:
///   - id: The note identifier from the `id` path component; the caller must own this note,
///     which the store verifies — the identifier alone does not establish ownership.
///   - body: The replacement content and the revision the caller observed.
/// - Returns: The updated note representation.
/// - Throws: `NoteStoreError.forbidden` if the authenticated user does not own the note,
///   mapped to `404`, and `NoteStoreError.revisionMismatch`, mapped to `409`.
func updateNote(id: NoteID, body: NoteUpdateBody) async throws -> NoteRepresentation { ... }
```

Each status code is tied to its cause at the correct layer: decoding failure (framework,
before the handler), `forbidden` and `revisionMismatch` (thrown here, mapped afterward). The
doc never says "returns 409" as though the handler produced the status itself.

## Verification discipline

Before documenting a status code, verify the mapper actually maps that error to it. Two
anti-patterns from the same hypothetical service:

```swift
// ❌ Invented from the error's name:
/// - Throws: `NoteStoreError.forbidden`, which the mapper answers with `403`.
// The mapper in fact folds `forbidden` into `404` to conceal existence. The comment is wrong.

// ❌ Inferred from a method name:
/// Requires the `notes.write` scope, because this handler is named `guardedUpdate`.
// Nothing enforces a scope here; the name is not a guarantee. Inspect middleware
// configuration before claiming it.
```

Names, attributes, and error cases are not behavioral evidence. Status codes and authorization
claims come from reading the mapper, middleware configuration, and tests.
