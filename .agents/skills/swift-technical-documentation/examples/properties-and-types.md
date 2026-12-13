# Properties and types

Several examples below use real code from `Sources/FoundationPlus/Clocks/Unix/`, whose
shipped documentation is reproduced verbatim — except the `UnixClock` protocol example, a
light condensation of the shipped doc comment. The remaining examples are hypothetical.

## Property summary: noun, not verb

**Prefer:**

```swift
/// The `Date` representation of this instant.
///
/// This is useful for interoperating with APIs that still use `Date`. This conversion may
/// lose precision that this instant represents exactly, as `Date` stores time as a `Double`.
public var date: Date { ... }
```

**Avoid:**

```swift
/// Converts this instant to a Date.
///
/// Since Date stores time as a Double, this conversion may lose precision.
public var date: Date { ... }
```

Properties are state, not actions: the summary is a noun phrase naming what the value *is*,
where the avoided summary narrates the conversion as an action. The details add information
the summary lacks — the purpose and the precision caveat — rather than restating it.

## A second paragraph earns its place

**Prefer:**

```swift
/// The number of seconds since the Unix epoch.
///
/// This is useful for interoperating with C-based systems and libraries (such as Python)
/// that typically represent Unix timestamps in whole seconds.
var secondsSinceEpoch: Int64 { ... }
```

**Avoid:**

```swift
/// The number of seconds since the Unix epoch.
var secondsSinceEpoch: Int64 { ... }
```

A summary alone can be complete, so the avoided version is not malformed — it leaves unstated
the interop context that makes the property worth having: which ecosystem the declaration
serves and the convention it follows. That is the information a second paragraph earns its
place with.

## Boolean property ("Whether")

**Prefer:**

```swift
/// Whether the caller has opened this note since its last revision.
///
/// This is derived from the caller's reading state, not from the note itself, so it varies by
/// caller for a shared note.
public var isUnread: Bool { ... }
```

**Avoid:**

```swift
/// Returns true if the note hasn't been read.
public var isUnread: Bool { ... }
```

Boolean summaries begin with "Whether" followed by the condition reported; the avoided summary
opens with "Returns", which property summaries never do. The details state what the value
represents (whose reading state governs it) — not the comparison that computes it.

## Meaning, not computation

**Prefer:**

```swift
/// The number of notes visible to the caller.
///
/// Visibility follows the caller's workspace membership at access time. This count can differ
/// from the total number of notes the caller owns, because shared notes the caller lost access
/// to are excluded while owned notes remain counted even when empty.
public var visibleNoteCount: Int { ... }
```

**Avoid:**

```swift
/// The number of visible notes, computed by counting the entries in `visibleEntries`, which
/// is built by filtering all notes by the caller's workspace membership.
public var visibleNoteCount: Int { ... }
```

The avoided version walks the reader through the implementation recipe. The preferred version
describes what the value means to callers and calls out the distinction (visible versus owned)
that developers actually need to use it correctly.

## Units and interpretation

```swift
/// The whole number of seconds since the Unix epoch and the sub-second component in
/// nanoseconds.
///
/// This represents the number of seconds, which may be negative for instants prior to the Unix
/// epoch, and the nanosecond component, which is always nonnegative and less than 1e9, the
/// number of nanoseconds per second.
public var secondsSinceEpochAndNanoseconds: (seconds: Int64, nanoseconds: Int64) { ... }
```

Tuple labels, units, sign conventions, and component bounds are all explicit. A reader cannot
misinterpret `nanoseconds` as a total or assume both components share the instant's sign.

## Type: direct description with a supplemental deviation

**Prefer:**

```swift
/// A clock that reports time in Unix time as ``UnixInstant`` values.
///
/// While UTC is the standard for human-readable time, many data formats and network protocols
/// are defined in terms of Unix time. Using a Unix clock is often preferable when interacting
/// with these systems to avoid the complexities of timezone-aware conversion.
///
/// A Unix clock counts the number of non-leap seconds since 1970-01-01 00:00:00 UTC. This
/// differs from UTC in that Unix time ignores leap seconds, whereas UTC includes them. Because
/// of this, conversion between Unix time and UTC is discontinuous wherever a leap second
/// occurs.
///
/// This protocol mirrors the shape of `Clock`, except that it does not require `sleep`: a
/// conforming clock's time may be derived from a source that cannot reliably sleep until a
/// Unix deadline (e.g. ``ContinuousUnixClock`` tracks a monotonic clock).
public protocol UnixClock { ... }
```

**Avoid:**

```swift
/// A clock like `Clock`, except that it uses ``UnixInstant`` instead of its own instant type
/// and does not require `sleep`.
public protocol UnixClock { ... }
```

The avoided version defines the protocol primarily by comparison ("like `Clock`, except…").
The preferred version describes it as itself — what it reports, why that form of time exists,
and how it counts — before any comparison. The deviation from `Clock` (no `sleep`) is called
out because it is a real capability difference callers must know, but it appears last, as
supplemental context, and explains *why* the deviation exists.

## Behavioral caveats as contract

```swift
/// A clock that tracks the standard system wall-clock time.
///
/// This clock is not guaranteed to be monotonic or continuous, as it may be adjusted by
/// system processes such as NTP at any time.
public static var system: SystemUnixClock { ... }
```

```swift
/// Creates a clock that tracks a monotonic and continuous time source.
///
/// Because this clock is never adjusted, it may drift relative to other clocks over long
/// periods of time.
public static func continuous() -> ContinuousUnixClock { ... }
```

Non-obvious clock behaviors — adjustment, monotonicity, drift — belong in the contract
because callers choosing between these clocks need exactly this comparison. Each declaration
still describes itself first; the caveat paragraph states the consequence that follows from
the design ("never adjusted" → "may drift").
