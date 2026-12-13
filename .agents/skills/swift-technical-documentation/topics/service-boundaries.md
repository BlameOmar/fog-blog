# Service boundaries

Rules for documenting symbols that take part in a cross-component or cross-service
operation: what the symbol owns, where its local result ends and the broader business
outcome begins, and which downstream claims need verification.

Verify the responsibility of the current component and the contracts of relevant
dependencies against the repository guidance and architectural documentation. Describe the
portion of a cross-component operation the symbol owns, not the entire system, and reference
related components rather than reproducing their responsibilities or implementation details.
Distinguish a component's local result from the outcome of the broader business process, and
do not infer current behavior from dependency names — inspect configuration and
implementation instead.

Claims about status codes, authorization, and downstream completion are verified against
error mappers, middleware configuration, and tests before they are documented.

See a worked cross-boundary example in
[../examples/comprehensive-note-lookup.md](../examples/comprehensive-note-lookup.md).
