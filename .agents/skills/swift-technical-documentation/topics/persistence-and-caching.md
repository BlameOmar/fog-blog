# Persistence, caching, and completion

Rules for documenting state ownership between stores and caches, cache semantics,
transaction boundaries, and what "success" establishes for event or queue processing.

Identify authoritative state versus cached or derived state, and explain cache misses,
expiration, invalidation, and fallback behavior — distinguishing a missing cache entry from a
cached negative result. Describe key structure when correctness or isolation depends on it,
and verify whether cache failures affect the authoritative operation. Document transaction
boundaries and concurrency guarantees only when established by the implementation: never
imply that a local database transaction includes external calls or event publication, and
explain partial completion when multiple writes are not atomic. Where event or queue
processing exists and the implementation supports it, explain what triggers processing, what
state changes, duplicate and idempotency handling, and whether success means accepted,
persisted, published, delivered, or processed; do not infer exactly-once processing or
immediate consistency.

See the cached-negative-result example in [../examples/caching.md](../examples/caching.md).
