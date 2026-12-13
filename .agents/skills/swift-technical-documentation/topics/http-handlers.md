# HTTP handlers

Rules for documenting HTTP controllers and their endpoint handlers: the boundary contract,
and the three failure layers callers encounter.

A controller's type documentation explains the resource or operation it exposes and its
responsibility at the HTTP boundary, keeping endpoint-specific behavior on the handler rather
than repeating it in the type summary.

Handler documentation explains the operation performed, the source and role of the caller's
identity, relevant request constraints, the response including empty or fallback responses,
caller-relevant validation and authorization failures, and the side effects and what
successful completion establishes. Include the HTTP method and route when they help identify
the contract; do not merely translate attributes into prose.

Distinguish three layers that callers encounter together: an error thrown by the handler or
service, the status code produced by error mapping, and framework authentication or
request-decoding failures that occur before the handler runs.

See the handler examples in
[../examples/http-handlers.md](../examples/http-handlers.md).
