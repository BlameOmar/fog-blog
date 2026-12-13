# Glossary

> status: **living** · updated: 2026-12-13

Shared vocabulary across the FogBlog documentation. Check here when a term or badge feels
ambiguous, and keep usage consistent across Markdown and HTML siblings.

## Badge vocabulary

Badges mark four distinct dimensions. Each renders in HTML with a matching CSS class
(`badge draft`, `badge open`, …).

### Document status — maturity of an existing file

Set in a document's own header; every badge here describes a file that exists on disk.

- **brief** — scope, architectural invariants, and `open` design questions/risks are
  captured, but the detailed specification has not been written yet.
- **draft** — substantive design exists, including concrete proposals or mockups, but one or
  more `open` questions, spikes, or downstream contracts remain unresolved.
- **settled** — scope and decisions fixed; **zero** unresolved `open` questions remain in
  the document, and any cross-cutting assumptions have been validated against downstream
  designs.
- **living** — reference or index page continuously updated as decisions and terms evolve
  (e.g., this Glossary, Documentation Home, Design Hub).
- **superseded** — replaced by a newer document or decision; retained for historical
  context.

### Work queue — sequencing on hub cards and navigation

Used on hub cards and sidebar links alongside `brief` documents to show design priority.

- **next** — queued for the immediate design pass (`Data Model`, `Jobs & Worker`,
  `Console Surface`).
- **planned** — backlog after foundation contracts land (`Render Layer`, `Media Pipeline`,
  `ActivityPub`).

### Scope markers — release cut line

- **v1** — ships in the initial release.
- **deferred** — intentionally postponed beyond v1 (rendered as **post-v1** while v1 is in
  flight), with extension seams preserved where noted.
- **never** — permanently out of scope; recorded explicitly to prevent scope creep or
  relitigation.

### Question marker

- **open** — an unresolved design question, prototype gate, or risk flagged inline so it
  remains greppable in source. Do not remove an `open` tag until the concrete tradeoff is
  decided and recorded in prose.

## Services & commands

### Services

- **`blog` service** (`fogblog blog`) — default HTTP service: zero-cookie SSR public HTML,
  Atom feeds, search, WebFinger (`/.well-known/webfinger`), local-filesystem media serving
  (when local `ObjectStore` is configured), and `/activitypub/*` endpoints (unless split to
  `fogblog activitypub`).
- **`console` service** (`fogblog console`) — authenticated authoring/admin HTTP service on
  its own origin: htmx HTML fragments and full pages, custom-element static assets, media
  presign/upload endpoints, and authenticated draft-preview rendering.
- **`activitypub` service** (`fogblog activitypub`) — optional standalone HTTP service for
  deployments hosting ActivityPub endpoints on a dedicated hostname (e.g. `ap.example.com`).
  When enabled, `/activitypub/*` routes are disabled on `fogblog blog`, while WebFinger
  remains on the public blog origin.
- **`worker` service** (`fogblog worker`) — background job processor draining Postgres queues:
  ActivityPub fan-out and HTTP deliveries, scheduled publishing, media validation/EXIF
  stripping/variant transcoding, CDN cache-tag purges, outbound transactional email, and
  orphan/expired-row cleanup.

### Commands

- **`fogblog` executable** — single Swift binary and container entrypoint; subcommands
  select an HTTP service role, the worker, or an operational CLI command.
- **`migrate` command** (`fogblog migrate`) — runs versioned, forward-compatible `.sql`
  database migrations.
- **`bootstrap` command** (`fogblog bootstrap`) — CLI provisioning tool: seeds initial site
  settings and the first admin account (or generates emergency admin invite/reset links) in
  Postgres, and optionally emits deployment config/secret templates for Compose, Kubernetes,
  or cloud secret providers.

## Technology

- **ActivityPub** — W3C federation protocol used as a publish/follow channel (signed
  outbound activities, verified inbound HTTP signatures, WebFinger discovery, `sharedInbox`
  delivery deduplication).
- **ActivityPubSigner** — protocol abstracting federation private-key signing and public-key
  advertisement; backed by `swift-configuration` secrets (or external KMS) so private keys
  never need to live in Postgres.
- **Atom** — RFC 4287 syndication feed format (with RFC 5005 paging links) served at
  `/feed.atom`, `/feed/<slug>.atom`, and `/user/<username>/feed.atom` (`.xml` aliases `301`
  to `.atom`).
- **CachePurger** — protocol abstracting edge cache invalidation by cache tag (Cloudflare
  implementation in cloud deployments; no-op implementation when running without a tag-aware
  CDN).
- **Cloudflare** — optional edge TLS/DNS/CDN layer providing HTML/Atom edge caching
  (`CDN-Cache-Control`, `Cache-Tag` purge, and `Vary` Cache Rules) plus optional edge access
  policies in front of the console hostname.
- **htmx** — vendored, pinned hypermedia library (4.x, `fetch()`-based, explicit
  `:inherited` attribute inheritance): drives HTML-over-HTTP interactions in `fogblog console`
  and progressive enhancement on `fogblog blog`.
- **Mailer** — protocol abstracting outbound transactional email (HTTP email APIs or SMTP,
  dispatched via `fogblog worker`) for staff invitations, password resets, and security
  notices; distinct from marketing newsletters.
- **ObjectStore** — protocol abstracting media blob storage with two supported backends:
  S3-compatible object storage (Cloudflare R2, AWS S3, RustFS) and local-filesystem storage
  (shared volume for single-node self-hosted installs).
- **Postgres / PostgresNIO** — primary relational datastore (no ORM; SQL in repository
  types), full-text search (`tsvector` + GIN), and transactional job queues (`SKIP LOCKED`
  claim leases + `LISTEN/NOTIFY` wakeups).
- **Swift / Hummingbird** — backend language (Swift 6.x) and lightweight async HTTP server
  framework.
- **Swift Configuration** (`apple/swift-configuration`) — structured configuration and
  secret-reading library (`ConfigReader` + `SecretsSpecifier` log redaction) used across all
  `fogblog` roles.
- **UUIDv7** — RFC 9562 time-ordered 128-bit identifier standardized across FogBlog primary
  keys; stored as native 16-byte `UUID` in Postgres and formatted concisely (e.g. Crockford
  Base32) in URLs and external tokens.
- **WebFinger** — RFC 7033 discovery endpoint (`/.well-known/webfinger`) resolving
  `acct:<handle>@<blog-host>` to ActivityPub actor URLs.

## Domain

- **blog-actor model** — FogBlog's federation posture: ActivityPub functions strictly as a
  publish/follow broadcast channel with signed outbound deliveries, verified inbound
  `Follow`/`Undo`, blocklists, and actor kill-switches—not a microblogging social network or
  reply/comment thread host.
- **canonical slug** — the single active permalink slug for a post in `post_slug` (enforced
  via partial unique index); historical slugs remain in `post_slug` and `301` to the
  canonical slug.
- **published revision** — the immutable revision snapshot currently pointed to by a post's
  `published_revision_id`; exclusively drives public rendering, feeds, and the FTS search
  index.
- **revision snapshot** — immutable capture of a post's Markdown body and structured
  metadata, keyed by UUIDv7, enabling diffing, rollback, and asset reference pinning.
- **working draft** — unpublished authoring state (draft edits and autosaves) maintained
  separately from a post's `published_revision_id`, allowing authors to iterate on an
  already-published post over multiple sessions without mutating live content or search
  results until explicitly publishing an update.
