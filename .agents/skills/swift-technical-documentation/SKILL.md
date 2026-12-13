---
name: swift-technical-documentation
description: Write, review, or refine Swift documentation comments (doc comments) for libraries and services. Use whenever writing or modifying Swift code (classes, structs, protocols, functions, initializers, properties, operators, or HTTP handlers), since new or changed declarations need doc comments and existing comments may need updating, and also when asked to write, improve, or review doc comments or API documentation on their own. Emphasizes accurate contracts, useful design rationale, structured-concurrency behavior, and service boundaries.
---

# Swift technical documentation

## Purpose

Write documentation that helps developers understand what a symbol represents or does, how to
use it correctly, what behavior callers can rely on, and why non-obvious constraints or design
decisions exist.

Prefer specific, verified explanations over boilerplate. Keep descriptions focused on the
documented symbol. Reference related symbols rather than redefining them.

Do not invent guarantees, rationale, or failure modes to make documentation appear complete.

## Applying this skill in another project

This skill is project-independent. Where it depends on configuration (language mode, upcoming
features, documentation tooling, lint rules, or repository conventions), inspect the project
and follow what it actually does. When project guidance conflicts with this skill, project
guidance wins.

## Workflow

1. Read the applicable repository guidance.
2. Inspect the declaration, implementation, relevant callers, and tests.
3. Identify its contract, side effects, constraints, and non-obvious behavior.
4. Write or refine documentation without changing runtime behavior.
5. Verify that each claim is supported by the implementation, tests, or authoritative project
   guidance.
6. Run the project's configured formatter and linter (check its guidance, CI, or config files
   such as `.swift-format`) and resolve any diagnostics in the touched files.

When the contract is ambiguous, ask for clarification or flag the uncertainty rather than
silently choosing an interpretation.

When the declaration you are documenting matches one of the sections under Cross-cutting
technical context, read that section's linked topic file before writing. When applying a
rule to an unfamiliar kind of declaration, read the matching file listed under
[Examples](#examples).

## General documentation standards

These standards govern every documented declaration. They begin with guidelines that apply
universally, then cover the core language constructs — types and protocols, properties, and
functions and initializers — and close with concurrency and isolation, which shapes the
contract of any asynchronous declaration.

### Universal guidelines

#### Format and tone

Every documented symbol follows this structure:

```swift
/// A concise summary.
///
/// Detailed explanation of behavior, purpose, or constraints.
///
/// - Parameter parameterName: Description.
/// - Returns: Description.
/// - Throws: Description.
```

With two or more parameters, use the grouped form instead:

```swift
/// - Parameters:
///   - first: Description.
///   - second: Description.
```

Use `///` for documentation comments and `//` for ordinary comments. Don't use block comments
(`/* */` or `/** */`), and don't introduce them. If you find one in code you're touching,
convert it to line comments, unless the project's guidance says otherwise.

The first paragraph is the summary, and details are separated from it by a blank line.
Summaries of properties and types may be noun phrases; details are always complete sentences.
Add details only when they contribute information: do not manufacture a second paragraph that
merely repeats the summary. Avoid introductory filler such as "This function does…"; start
directly with the action. Use ordinary `//` comments for implementation-local reasoning that
is not part of the declaration's contract. Explain current behavior; avoid historical
narratives unless they explain a constraint that still matters, and never infer current
behavior from historical names or legacy abstractions — names, attributes, and error cases
are not behavioral evidence, so verify claims against configuration, implementation, and
tests.

#### Local focus, references, and markup

Keep descriptions focused on the documented symbol's own purpose and contract. Reference
related symbols rather than redefining their responsibilities or reproducing their
implementation details. Describe the effects of delegated behavior when they affect this
symbol's callers, and link to the responsible symbol for further detail. Every declaration
must be understandable without opening another declaration, so never substitute comparisons,
delegation chains, or implementation recipes for a direct description; comparisons belong
only as supplemental context when they explain a meaningful distinction.

Reference resolvable Swift symbols with DocC symbol links, which are written in the source
by wrapping the reference in doubled backticks (two backticks on each side of the name).
Reference standard-library types like `Date` by name alone when the link would add nothing.
Use single backticks for literal values, configuration keys, routes, queue names, and
wire-format fields, and standard Markdown links for external references. Avoid hard-coded
developer-specific filesystem paths.

Swift's argument labels are part of a function's identity, so a symbol link written with the
full label form identifies exactly one overload: use the full label form when related
overloads exist, and include parameter types when labels alone are ambiguous. Use a bare
name only when no overload ambiguity exists, and ensure every link resolves from the
documented declaration. A link supplements the documentation; it never replaces the symbol's
own contract.

Verify that every link resolves. First check whether the project can build documentation:
look for the `swift-docc-plugin` dependency in `Package.swift`, or an existing documentation
build step in the project's scripts or CI. If one is present, build the documentation (for
example `swift package generate-documentation`) and fix every unresolved-link warning in the
touched files. If none is present, verify each link by hand: confirm the symbol exists, is
visible from the documented declaration, and that the label form selects the intended
overload. Never report a link as verified by a build that wasn't run. Neither the compiler nor
a formatter validates links, and an unresolved link produces only a warning. Links to
`internal`, `private`, or `fileprivate` symbols don't resolve in published documentation; in
doc comments for public symbols, describe such behavior without linking to it.

### Core language constructs

#### Types and protocols

Type and protocol summaries are noun-focused, and documentation describes what the type
represents, its responsibility and role in the system, its important invariants and usage
constraints, and the relevant boundaries between domain models, transport representations,
persistence models, and external clients. Explain why an abstraction exists when its
motivation is non-obvious.

Describe the type directly rather than defining it primarily through a comparison with
another type. When the type deliberately deviates from a standard library or familiar
counterpart — in capability, precision, or behavior — call the deviation out, but as a
supplemental detail after the direct description, never as the type's definition. Contrast
alternatives only when the distinction helps developers use the type correctly. Do not
narrate framework wiring or list collaborators in prose unless that information explains
behavior.

Protocol requirements state their own contracts and impose any obligations on conforming
types. DocC itself reports no diagnostic for a missing doc comment — it silently synthesizes
a placeholder summary — so the framework gives this duty no enforcement, though a project's
own lint rules may. Either way, the local-focus rule requires every declaration to be
understandable on its own — something deferring to the requirement's documentation never
provides. Give every override and witness its own doc comment: restate the contract it
satisfies in its own words, consistent with the requirement's documentation rather than
contradicting it, and explicitly call out changed behavior or added constraints. When
behavior is unchanged, the restated contract stands on its own without a "same as the
requirement" note.

See the type examples in [examples/properties-and-types.md](examples/properties-and-types.md),
and a worked witness in [examples/caching.md](examples/caching.md).

#### Properties

Property summaries are noun-focused and never begin with "Returns" or "Converts". Booleans
are the exception: begin a boolean property's summary with "Whether" followed by the
condition it reports. Describe what the value represents, not how it is computed — for
example, do not explain the null check behind a boolean derived from an optional property —
except when the computation itself affects callers, in which case explain expensive work,
mutable state, or side effects. Document units and interpretation for timestamps, durations,
counts, and limits, and distinguish absent, unknown, unavailable, and empty values whenever
the implementation distinguishes them. Overridden and witnessed properties carry the same
doc-comment duty stated under Types and protocols.

See the prefer/avoid examples in
[examples/properties-and-types.md](examples/properties-and-types.md).

#### Functions and initializers

Document functions and initializers as callable contracts: their action, inputs, result,
failures, and preconditions.

##### Summaries

Start with an action describing observable behavior, such as "Retrieves a note for the
authenticated user", "Publishes a note change event", or "Creates a new clock instance with
a time offset".

##### Parameters

Document every parameter. For a single parameter, use `- Parameter name:`. For two or more,
use one grouped `- Parameters:` list with a nested `- name:` entry for each parameter, as in
the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
Don't mix the two forms in one comment. Explain meaning and constraints rather than merely
restating the Swift type: optionality, defaults, units, identifier domains, and
meaningful empty values. Document generic type parameter constraints where they matter, and
document initializer dependencies by their responsibility.

##### Return values

Document every non-`Void` return value with `- Returns:`, explaining optionality, empty
results, ordering, filtering, and partial results where applicable. Do not add a meaningless
`- Returns: Void`, and do not merely repeat the type name. For asynchronous handles (`Task`,
`AsyncStream`, and similar), see Concurrency and isolation.

##### Errors and preconditions

Use `- Throws:` for failures callers should understand or handle, stating the condition that
causes each error. For typed throws, name the concrete error type and the condition for each
case, and omit `- Throws:` when the error type is `Never`; whether a declaration should use
typed throws is a project convention, so follow the project's guidance. Do not inventory every
incidental thrown or dependency error.

Distinguish propagated failures from failures that are swallowed, logged, retried, or
converted into another result, and never describe an error as thrown when the implementation
catches it and returns a fallback. Use `- Precondition:` when the caller must uphold an
invariant, and state what happens when it is violated.

##### Related methods and overloads

Document each method directly: its operation, parameters, result, and relevant constraints.
Do not use "Like `otherMethod`, but…" or "Equivalent to `otherMethod`, except…" as its
primary documentation. Some repetition is appropriate when it makes each declaration
understandable independently. Mention differences only as supplemental context when they help
callers choose between related methods or overloads, and reference related methods without
reproducing their implementation or redefining their contracts.

Async functions follow Concurrency and isolation in addition to these rules, and overridden
and witnessed functions carry the same doc-comment duty stated under Types and protocols.

See the worked examples in
[examples/functions-and-initializers.md](examples/functions-and-initializers.md).

### Concurrency and isolation

Swift's concurrency model is part of the language itself, and `async`, `throws`, and
isolation modifiers are part of every asynchronous declaration's contract. Document what the
implementation actually does, never what the keywords merely imply. Guidance divides in two:
Swift's own mechanics, and general concurrency principles that apply beyond Swift — to
interactions with non-Swift APIs, legacy code, and OS or framework concurrency patterns.

#### Swift-specific guidance

An `async` declaration alone promises only that the function may suspend, so never infer
claims about suspension timing or thread occupancy from the keyword — verify them against the
implementation before stating them. Swift's model expects asynchronous work to suspend rather
than block, and suspension is available even around blocking work, so an implementation that
occupies the calling thread while awaiting is a defect to flag, not a contract to document.

Isolation requirements are enforced by Swift's type system, so documenting one states a fact
rather than policing callers: name the actor or executor context a declaration requires when
it matters to callers, and include the consequences callers actually experience, such as
main-actor work being ordered against queued UI updates. Correctness that instead depends on
caller-side executor discipline — running elsewhere races non-`Sendable` state — lies outside
what Swift's isolation and `Sendable` checking enforce; treat such a requirement as a design
defect to flag, not a contract to document. Check before flagging: an inherited-isolation
contract such as "runs on the caller's isolation" is compiler-enforced, so document it as a
fact rather than flagging it; reserve flagging for requirements the type system genuinely
cannot express.

State whether concurrent work is awaited, returned to the caller as a handle, or detached,
and make completion claims match the disposition: awaited work completes by return, a
returned handle establishes only the handoff, and detached work is not established by the
call at all.

For `AsyncSequence` and other asynchronous containers, explain the relevant execution
semantics: when work starts, whether iteration repeats it, and what errors reach the
consumer.

##### Isolation inheritance and ownership

The project's language mode and enabled upcoming features set the default isolation of
asynchronous functions, so verify what the project actually does (in `Package.swift` or build
settings) and document that default when it matters to callers. Under
`ApproachableConcurrency` (which enables `NonisolatedNonsendingByDefault`) or
`NonisolatedNonsendingByDefault` directly, a nonisolated `async` function runs with its caller's
isolation — its actor when the caller is actor-isolated, the concurrent executor otherwise;
without it, such a function runs on the global concurrent executor. State an explicit modifier
when it overrides the default: `nonisolated(nonsending)` carries the caller-isolation behavior
and is documented the same way, while `@concurrent` moves the function to the concurrent
executor and does not inherit the caller's isolation, so its arguments and results must be
`Sendable` or `sending` — say so. For `isolated` parameters, including `#isolation`, state
which actor the function runs on.

Document ownership and `Sendable` where they shape the contract. A `sending` argument
transfers to the callee, so the caller can't use it after the call, and a `sending` result is
free of the callee's isolation. For `Sendable` conformances, including `@unchecked Sendable`,
name the invariant that makes the conformance safe, such as lock-protected state; an unchecked
conformance with no stated invariant is a defect to flag. For `~Copyable` and `~Escapable`
types and `borrowing`, `consuming`, and `inout` parameters, document consumption and lifetime
only when callers need it.

#### General concurrency guidance

Treat cancellation and timeouts as separate failures with different consequences.
Cancellation ends the wait without touching work already performed externally — it never
rolls back external writes — while a timeout leaves the remote outcome unknown, because the
operation may still be in flight (see also
[topics/external-dependencies.md](topics/external-dependencies.md)). Document
cancellation behavior whenever it affects resource cleanup, side effects, or partial
completion, and never equate non-observation with non-occurrence.

When Swift code wraps non-Swift concurrency — callback-based APIs, dispatch queues, locks,
or other services whose semantics Swift's type system cannot see — document what callers
actually observe through the bridge, not what Swift's structured-concurrency semantics would
suggest: whether cancellation reaches the wrapped operation at all, what completion of the
wrapper establishes about the underlying work, and whether the underlying API's errors
surface as thrown errors or as values. Verify these claims against the bridge implementation.

Legacy Swift code and OS or framework concurrency patterns carry requirements Swift's checking
cannot express — thread affinity, callback queues, observer lifetimes. Document such a
requirement when the API or framework itself establishes it, since callers genuinely
experience it and no type enforces it. The discriminator against the Swift-specific case
above is whether the type system could have expressed the requirement: a pre-concurrency
boundary it cannot see is a contract to document, while a Swift-native declaration that could
have used isolation but does not is a defect to flag.

See these behaviors in
[examples/concurrency-and-identity.md](examples/concurrency-and-identity.md).

## Completeness and scope

Completeness is task discipline. Document every public declaration within the requested
scope, including properties, initializers, operator functions, subscripts, and overrides.
Document internal and private declarations when their invariants or rationale are
non-obvious. Do not edit generated code, and do not expand a targeted documentation task
into a repository-wide rewrite without approval.

## Cross-cutting technical context

The topics below are domain-specific; apply their rules only when relevant to the documented
symbol, never as boilerplate to every declaration.

### Service boundaries

Read [topics/service-boundaries.md](topics/service-boundaries.md) when the documented symbol
only performs part of a larger operation: it calls other components or services, delegates
to dependencies, feeds results into a broader business process, or its behavior — status
codes, authorization, downstream completion — actually lives in error mappers, middleware, or
configuration rather than in the declaration itself.

### HTTP handlers

Read [topics/http-handlers.md](topics/http-handlers.md) when documenting HTTP surface area:
controllers and route handlers, declarations carrying method and route attributes, anything
that answers with status codes or encodes request and response bodies at the transport
boundary.

### Caller identity and authorization

Read [topics/identity-and-authorization.md](topics/identity-and-authorization.md) when an
operation depends on who is calling — an authenticated user, a service identity, an explicit
actor or identity parameter — or when it involves ownership checks, workspace or tenant
scope, access denial, visibility filtering, or client-facing permission flags. Also read it
when a documented claim depends on ambient state — `TaskLocal` values, logging, tracing, or
transaction context — surviving a task or executor boundary.

### External calls and failure handling

Read [topics/external-dependencies.md](topics/external-dependencies.md) when the symbol
reaches outside the process — HTTP or SDK clients, remote services, brokers — or when its
contract involves timeouts, retries, or responses that may never arrive.

### Persistence, caching, and completion

Read [topics/persistence-and-caching.md](topics/persistence-and-caching.md) when the symbol
stores or retrieves state: databases and transactions, cache reads and invalidation, event
publication or queue processing, or any declaration where what a successful return actually
establishes is in question.

### Identifiers, time, and representation

Read [topics/identifiers-and-time.md](topics/identifiers-and-time.md) when documenting
identifier types or the wire forms they accept, and for anything temporal: timestamps,
durations, calendars, clocks, unit or precision conversions, and declarations that exist to
interoperate with another ecosystem's representations or conventions.

### Serialization and localization

Read [topics/serialization-and-localization.md](topics/serialization-and-localization.md)
when documenting `Codable` conformance or serialized representations — especially optional
fields and `null` handling, custom coding, or encoder strategies — or locale-dependent
formatting such as pluralization and interpolated text.

## Examples

The example files contain mostly hypothetical notes-service code, plus real clock code from
this project's `FoundationPlus` target. Read only the files relevant to the declaration you
are documenting.

| File | Read when documenting |
| --- | --- |
| [examples/functions-and-initializers.md](examples/functions-and-initializers.md) | Functions, initializers, errors, preconditions, async completion |
| [examples/related-methods.md](examples/related-methods.md) | Related methods, overloads, and operators |
| [examples/properties-and-types.md](examples/properties-and-types.md) | Properties, booleans, and other types |
| [examples/http-handlers.md](examples/http-handlers.md) | HTTP controllers and handlers |
| [examples/concurrency-and-identity.md](examples/concurrency-and-identity.md) | Structured concurrency, suspension, isolation inheritance and ownership, timeouts, `AsyncSequence`, and identity across task boundaries |
| [examples/caching.md](examples/caching.md) | Cache lookups, cached negative results, and witnesses |
| [examples/comprehensive-note-lookup.md](examples/comprehensive-note-lookup.md) | A complete boundary: domain model, transport representation, reader contract, and controller |

## Review checklist

- [ ] No unsupported guarantees or invented rationale were added; every claim is supported by
      the implementation, tests, or authoritative project guidance.
- [ ] Runtime behavior and unrelated code remain unchanged.
- [ ] The project's configured formatter and linter were run on the touched files and their
      diagnostics resolved.
- [ ] Details contribute information rather than repeat the summary, and caveats appear only
      where relevant to the documented symbol — never as boilerplate.
- [ ] No block comments (`/* */` or `/** */`) remain in the touched code.
- [ ] Names and attributes have not been mistaken for behavioral guarantees.
- [ ] Descriptions focus on the documented symbol rather than redefining related symbols.
- [ ] Each declaration is understandable independently.
- [ ] Doc comments use doubled backticks for symbol links and single backticks for literals,
      configuration keys, routes, queue names, and wire-format fields, Markdown links for
      external references, and no hard-coded developer-specific filesystem paths.
- [ ] Symbol links resolve and identify the intended overload via argument labels, verified by a
      documentation build when the project has one and by hand otherwise.
- [ ] Type and protocol summaries describe what the type represents, and deviations from
      standard library or familiar counterparts appear as supplemental details, not as the
      primary definition.
- [ ] Overridden and witness public declarations have their own doc comments consistent with
      (and extending) the protocol requirement.
- [ ] Property summaries are noun-focused and never begin with "Returns" or "Converts", and
      boolean property summaries begin with "Whether".
- [ ] Property documentation describes meaning rather than how the value is computed, unless
      the computation affects callers.
- [ ] Absent, unknown, unavailable, and empty values are distinguished where the implementation
      distinguishes them.
- [ ] Function and initializer summaries describe actions.
- [ ] Parameters, meaningful type parameters, and initializer dependencies are documented, using
      `- Parameter name:` for one parameter and a grouped `- Parameters:` list for two or more.
- [ ] Relevant optionality, units, defaults, and empty-result behavior are explicit.
- [ ] Non-`Void` return values explain their semantics.
- [ ] Caller-relevant errors and preconditions are documented with their conditions,
      typed-throws error types are named, and incidental errors are not inventoried.
- [ ] Related methods, including overloads, have direct documentation, not primarily "Like X,
      but Y" comparisons.
- [ ] Suspension and isolation claims were verified against the implementation, not
      inferred from keywords; correctness left resting on caller discipline is flagged,
      not documented.
- [ ] Concurrent work's disposition — awaited, returned as a handle, or detached —
      matches the completion and side-effect claims.
- [ ] `AsyncSequence` consumption semantics are explained where such a type is documented: when
      work starts, whether iteration repeats it, and which errors reach the consumer.
- [ ] Isolation inheritance, `sending`, and `Sendable` invariants are documented where they
      affect callers.
- [ ] Cancellation and timeout consequences are documented as distinct wherever either is
      relevant.
- [ ] Public declarations within scope are covered.

## References

Authoritative language and tooling references are the
[Swift documentation comment guidelines](https://www.swift.org/documentation/api-design-guidelines/),
[DocC documentation](https://www.swift.org/documentation/docc/),
[Swift concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/),
the [Swift Evolution proposals](https://github.com/swiftlang/swift-evolution/blob/main/README.md)
behind the language features documented here, and
[Swift's Encoding and Decoding](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/codable/)
chapter. Alongside them sit the applicable repository guidance and architectural
documentation, and the relevant implementations, callers, tests, and framework documentation
for whatever is being documented.
