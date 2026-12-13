# External calls and failure handling

Rules for documenting calls a symbol makes outside the process: timeout and retry behavior,
which failures propagate versus fall back, and what an absent response actually establishes.

Where relevant, explain which external operation the symbol performs, meaningful timeout and
retry behavior, which failures propagate and which produce fallbacks, whether retrying can
repeat side effects, and whether a timeout leaves the outcome unknown. Do not equate "no
response received" with "the remote operation did not happen." Describe caller-visible
dependency behavior without reproducing client wiring, transport internals, or retry
configuration that callers do not need.

See the timeout-versus-cancellation examples in
[../examples/concurrency-and-identity.md](../examples/concurrency-and-identity.md).
