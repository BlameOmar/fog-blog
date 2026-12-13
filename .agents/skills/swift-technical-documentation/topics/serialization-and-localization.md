# Serialization and localization

Rules for documenting wire-format behavior — absent fields versus explicit `null`,
synthesized versus custom `Codable` — and locale-dependent formatting.

Explain omitted fields, explicit `null` values, defaults, and compatibility behavior when
they affect consumers.

For synthesized `Codable`, an optional property is decoded with `decodeIfPresent`, so an
absent key and an explicit `null` both decode to `nil` and can't be told apart. Synthesized
encoding uses `encodeIfPresent`, so a `nil` optional is omitted from the output rather than
written as `null`. A format that distinguishes "absent" from `null` from a value needs custom
`encode(to:)` and `init(from:)` (for example `contains(_:)`, `decodeNil(forKey:)`, and
`encodeNil(forKey:)`), typically through a dedicated wrapper type. Document which behavior the
format actually uses, and verify it against the real encoder and decoder, including settings
such as `JSONEncoder`'s strategies, because custom coding and `CodingKeys` change the result.

Distinguish in-memory values from their serialized representation. Document relevant locale
selection, interpolation, pluralization, and fallback behavior, and describe the actual
encoder's or decoder's behavior when it matters — do not assume all formatters handle
patterns identically. Never imply that downstream clients validate, repair, or reinterpret
malformed output.

See "A tri-state field" and "The transport representation" in
[../examples/comprehensive-note-lookup.md](../examples/comprehensive-note-lookup.md).
