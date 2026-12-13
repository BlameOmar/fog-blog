# Identifiers, time, and representation

Rules for documenting identifier domains and wire formats, timestamp units and conversions,
non-obvious clock behaviors, and cross-ecosystem interoperability.

Distinguish identifier domains, such as user, workspace, and note identifiers, and verify
accepted wire formats and parsing behavior rather than assuming that a string accepts every
representation of its underlying type. State units, time zones, interval boundaries, and
rounding behavior where relevant; distinguish a calendar date, an absolute instant, and a
local date-time; explain precision loss or normalization during conversion; and never infer
timestamp units from a numeric type. Call out non-obvious clock behaviors when documenting
clocks — monotonicity versus wall-clock time, drift, and potential adjustment (e.g., NTP) —
and when a declaration exists to interoperate with another ecosystem (C, Foundation,
JavaScript), state which ecosystem it serves and the common convention it follows.

See "The identifier" in
[../examples/comprehensive-note-lookup.md](../examples/comprehensive-note-lookup.md), and
"Units and interpretation" and "Behavioral caveats as contract" in
[../examples/properties-and-types.md](../examples/properties-and-types.md).
