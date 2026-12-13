# Caller identity and authorization

Rules for documenting whose identity governs an operation, how it propagates across
boundaries, and how access restrictions and visibility filtering reach callers.

State whose identity governs the operation: an authenticated caller, a service identity, or
an explicitly supplied actor. Explain meaningful differences between caller identity,
resource ownership, and workspace or tenant scope. Do not assume thread-local or `TaskLocal`
values, logging, tracing, or transaction state survive task or executor boundaries; verify
the propagation mechanism before documenting such guarantees. When identity is passed
explicitly, document its role rather than prescribing a particular token format or
authentication framework, and never treat an identity parameter as proof that authorization
has been enforced.

Document access restrictions and visibility filtering that affect callers, and distinguish
rejected access from resources omitted or represented as absent. Explain intentional
concealment of resource existence when it is part of the contract. When action permissions
are exposed to clients, keep their documented meaning aligned with server enforcement: never
imply that hiding a client action is access control, and never claim that resource
identifiers supplied by callers establish ownership or tenant membership.

See an example of passing identity explicitly across a task boundary in
[../examples/concurrency-and-identity.md](../examples/concurrency-and-identity.md).
