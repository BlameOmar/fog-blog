# FogBlog — Architecture Overview

> status: **draft** · updated: 2026-12-13

Architectural baseline for FogBlog and contract boundary for the seven downstream
[design documents](../design/index.md). Marked **draft** until cross-cutting `open` design
questions handed off to those specs are resolved and verified.

> **Doc format:** Markdown/HTML sibling pair, no build step. This file is canonical;
> `overview.html` mirrors it with blueprint SVGs from `../assets/diagrams/`.

## 1. Purpose

FogBlog is a cloud-native mini-blog: a fast, privacy-respecting public website for readers;
a responsive web console for bloggers and their staff; first-class syndication (Atom) and
federation (ActivityPub). Targeted at individuals, families, and small teams, self-hostable
on a single box or deployable as stateless containers on Compose, Kubernetes, or container
PaaS platforms.

### Non-goals

- **never** **No local comments:** FogBlog does not accept, store, or moderate reader
  comments.
- **never** **No visitor tracking:** no analytics beacons, third-party scripts, tracking
  pixels, visitor profiling, or persistent identifiers on the public origin.
- **never** **No multi-tenancy:** one deployment serves one blog. No `blog_id` partitioning.
- **never** **Not a social server:** ActivityPub is a publish/follow broadcast channel, not
  a microblogging timeline, inbox client, or reply tree.

## 2. System shape

One container image and one executable (`fogblog`), whose subcommands select the active
process role:

| Subcommand | Role |
|---|---|
| `fogblog blog` *(default)* | Public SSR HTML, Atom feeds, `/search`, `/.well-known/webfinger`, `/activitypub/*` (when not split), and local-FS media serving (when `ObjectStore` uses local disk). Bare `fogblog` runs this role. |
| `fogblog console` | Authoring/admin UI: htmx HTML pages & fragments, editor/island ES modules, media presign/upload routes, authenticated draft preview. |
| `fogblog activitypub` *(optional)* | Standalone ActivityPub HTTP service when operators split federation onto a dedicated hostname (e.g. `ap.example.com`). Disables `/activitypub/*` on `fogblog blog`; WebFinger stays on the blog hostname. |
| `fogblog worker` | Background job runner: ActivityPub fan-out & HTTP deliveries, scheduled publishing, media validation/EXIF strip/variants, CDN cache-tag purges, outbound transactional email, and periodic GC/reaper sweeps. |
| `fogblog migrate` | Executes versioned, backward-compatible `.sql` migrations. |
| `fogblog bootstrap` | CLI provisioning: seeds initial site row + admin user (or recovery token) in Postgres, and emits config/secret templates for target deployment providers. |

**Origin & host isolation:** In production, public traffic hits `blog.example.com` and staff
traffic hits `console.blog.example.com` (plus optional `ap.example.com`). Each HTTP service
mounts **only its own route table** and validates the incoming `Host` header against its
configured origin (returning `421`/`404` on mismatch) so a reverse-proxy or DNS misrouting
cannot expose `console` on the public hostname. Host validation is configurable so local
development can run services on localhost ports. Cloudflare (or any reverse proxy) sits in
front for TLS, DNS, and edge caching; Cloudflare Access on `console.blog.example.com` is
optional defense-in-depth, not a substitute for in-process `Host` and session enforcement.

```mermaid
flowchart LR
  U[Readers & feed apps] --> Edge[Cloudflare CDN / reverse proxy]
  A[Authors & staff] --> Edge
  F[Fediverse instances] --> Edge
  Edge --> B[fogblog blog]
  Edge --> C[fogblog console]
  Edge -. optional split host .-> AP[fogblog activitypub]
  B --> PG[(Postgres)]
  C --> PG
  AP -.-> PG
  W[fogblog worker] --> PG
  W --> OS[(ObjectStore: S3 or local FS)]
  B -. local FS media .-> OS
  A -. presigned PUT or console upload .-> OS
  W -->|cache-tag purge| Edge
  W -->|HTTP signatures| F
  W -->|invites & resets| M[Mailer: API / SMTP]
```

## 3. Technology & repository layout

- **Backend & configuration:** Swift 6.x + Hummingbird + `apple/swift-configuration`
  (`ConfigReader` with `SecretsSpecifier` redaction). `Package.swift` declares compatible
  semantic version ranges (avoiding exact-version diamond conflicts across SwiftNIO
  packages); exact versions are locked in `Package.resolved` and tested in CI against both
  the locked graph and latest minor releases.
- **Database:** Postgres via **PostgresNIO**—no ORM. SQL lives in typed repository structs
  with a `.sql` migration runner. Rolling deployments require expand/contract migration
  discipline so `blog`, `console`, and `worker` stay compatible mid-rollout.
- **Object storage (`ObjectStore` protocol):** two concrete backends—**S3-compatible**
  (Cloudflare R2, AWS S3, RustFS in Compose/self-hosted S3) for cloud/multi-node installs,
  and **local filesystem** (shared volume) for single-node self-hosters. Never a silent
  no-op.
- **Transactional email (`Mailer` protocol):** supports outbound HTTP email APIs (e.g.
  Postmark/Resend/SES) and/or SMTP, dispatched via `fogblog worker` jobs for staff
  invitations, password resets, and security alerts. Local/minimal installs without an email
  provider fall back to admin-copied one-time invite/reset URLs and `fogblog` CLI recovery.
- **Job substrate (`JobQueue` protocol):** Postgres-backed queue using short claim
  transactions (`FOR UPDATE SKIP LOCKED` setting a lease timestamp + `LISTEN/NOTIFY`
  wakeups) so database connections are **never** held open across external HTTP calls or
  CPU-heavy media transcoding; expired leases are reclaimed by a reaper. Chosen so content
  mutations and their side-effect jobs commit atomically in one Postgres transaction. See
  [Jobs & Worker](../design/jobs-worker.md).
- **Templating & rendering:** Swift result-builder HTML DSL behind a thin `Template`
  protocol (leaving room for file-based templates post-v1), paired with server-side Markdown
  parsing and **server-side code syntax highlighting** so highlighted code works identically
  with JavaScript disabled, without FOUC, and across Atom and ActivityPub outputs.
- **Console frontend:** vendored, pinned **htmx 4** + plain custom elements served
  same-origin by `fogblog console` with no JS build toolchain (`web/` holds `htmx.min.js`,
  hand-written ES modules, and CSS). htmx 4 uses `fetch()` and disables implicit attribute
  inheritance by default (`:inherited` is required on ancestor attributes). The Markdown
  editor is a form-associated custom element (`<fog-editor>`) whose backing surface
  (`contenteditable="plaintext-only"` overlay vs. `<textarea>`, with a pre-bundled
  CodeMirror 6 escape hatch) is gated on a 3-browser prototype spike in
  [Console UI](../design/console-ui.md).
- **Public-site JavaScript:** HTML and CSS carry 100% of reading, code highlighting, feeds,
  and search. Optional JS is strictly progressive enhancement (e.g., htmx `"load older"`
  pagination or copy-code buttons); every link and form retains a working `href`/`action`.
- **Observability & security logging:** `swift-log` (structured JSON), `swift-metrics`, and
  `swift-distributed-tracing` (OTLP export). In dev and CI, telemetry exports to
  `grafana/otel-lgtm`; in production, processes export standard OTLP to the operator's
  collector (retention is enforced by the operator's observability backend/log driver, not
  inside stateless app containers). **Logging posture:** public and federation routes
  **never** log `User-Agent` or fingerprinting headers; client IP logging is supported for
  cybersecurity and bad-actor attribution (essential for single-VM self-hosters without an
  upstream WAF/SIEM) and controlled by a `swift-configuration` option so operators can
  disable app-level IP logging. **open** Explore deployment-aware out-of-the-box presets
  that disable app-level IP logging where upstream edge tooling preserves cyber-ops posture
  (see [Render Layer](../design/render-layer.md)).
- **Deployment & CI:** multi-stage `buildx` container image; out-of-box Docker Compose stack
  (including Postgres, RustFS, and optional `otel-lgtm`) and baseline Kubernetes manifests.
  GitHub Actions runs unit, Postgres/RustFS integration, and Playwright E2E suites against a
  seeded Compose stack.
- **SwiftPM package layout:** single monorepo package with library targets `Core` (domain
  models, protocols), `Store` (PostgresNIO repositories & migrations), `Render` (HTML DSL,
  Markdown pipeline, syntax highlighting), `ActivityPub` (federation protocol & HTTP
  signatures), `Jobs` (queue claims, worker runtime, outbound SSRF-safe HTTP/mail clients),
  plus executable target `fogblog` and static assets in `web/`.

## 4. Content & authoring model

- **Formats:** Markdown body source in v1 behind a `ContentRenderer` protocol (reserving an
  Asciidoc seam for post-v1).
- **Canonical structured metadata (no stored front matter):** title, publish/display
  timestamps, tags, summary, hero asset ID, kind (`post` | `recipe`), and slug live in
  structured Postgres columns and revision metadata snapshots. The editor buffer holds **body
  Markdown only**—front matter is neither stored nor synthesized, eliminating dual-source
  desync between the metadata rail and editor text (one-way front-matter extraction on paste
  or file import may be added purely as a client convenience in [Console UI](../design/console-ui.md)).
- **Working drafts vs. published revisions** (**v1**): every save records an immutable
  revision snapshot keyed by UUIDv7 (stored as native 16-byte `UUID` in Postgres and
  concisely string-encoded at URL boundaries). A post tracks its live `published_revision_id`
  separately
  from any in-progress **working draft**:
  - Public routes, Atom feeds, and the Postgres FTS index read **only** from
    `published_revision_id`.
  - Authors can save and autosave edits to an already-published post across multiple
    sessions without mutating the live article or leaking draft text into `/search`.
  - Clicking **Publish** (or **Publish update**) atomically advances
    `published_revision_id`, updates FTS, and enqueues CDN purge + ActivityPub jobs.
  - Optimistic concurrency (`baseRevision`) prevents silent lost updates between staff
    editors; details live in [Data Model](../design/data-model.md) and
    [Console Surface](../design/console-surface.md).
- **Permalinks & slug history:** `/post/<slug>` resolves to the post's current
  `published_revision_id`. Slugs remain editable after publication: `post_slug` maps all
  historical slugs to a post with a partial unique index enforcing at most one canonical
  slug per post; retired slugs return `301` to the canonical URL and share the post's cache
  tag. Public per-revision URLs are **post-v1** (URL prefix `/post/<slug>/rev/<id>`
  reserved so slugs cannot collide).
- **Recipes** (**post-v1** UI, **v1** seam): `kind` distinguishes `post` vs. `recipe` (auto-tagged
  `recipe`); exact structured recipe schema reservation vs. post-v1 migration is tracked in
  [Data Model](../design/data-model.md).
- **People & roles** (**v1**): users have public profiles at `/user/<username>` and
  roles (`author`, `editor`, `admin`). Public self-registration is **never** supported; new
  staff join only via admin-issued invitations. Solo operators never touch role management
  after `bootstrap`. Exact role permissions (cross-author editing, publishing, actor
  attribution) are flagged in [Console Surface](../design/console-surface.md).
- **Tags & search** (**v1**): tags have no standalone `/tag/...` route; tag chips link to
  `/search?tag=<tag>`. Search uses Postgres FTS (`tsvector` + GIN index over published
  content) combinable with tag filters; empty `q` + `tag` browses posts with that tag in
  reverse chronological order.

## 5. Public routes

| Route | Behavior |
|---|---|
| `/` | Homepage feed view (latest published posts; alias of `/feed/`) |
| `/feed/` · `/feed.atom` | Default site archive (HTML) and Atom feed (`.xml` `301`s to `.atom`) |
| `/feed/<slug>` · `/feed/<slug>.atom` | Subfeeds: saved tag include/exclude queries (`.xml` `301`s to `.atom`) |
| `/user/<username>` · `/user/<username>/feed.atom` | Author profile and per-author Atom feed (`.xml` `301`s to `.atom`) |
| `/post/<slug>` | Canonical post view (or `301` if `<slug>` is retired); `/post/<slug>/rev/*` reserved |
| `/search` | Postgres FTS (`?q=`) and/or tag filter (`?tag=`) |
| `/.well-known/webfinger` | Maps `acct:<handle>@<blog-host>` to ActivityPub actor URL |
| `/activitypub/*` | ActivityPub actors, inboxes, outboxes, objects (when not split to `fogblog activitypub`) |

**Feed pagination** (**v1**): HTML archives use keyset cursor pagination with a deterministic
exclusive boundary (`(published_at, post_id) < cursor`); Atom feeds use RFC 5005 paging
links (`rel="next"` older-entry pages). Subfeeds are console-managed saved queries with a
unique slug and include/exclude tag sets; boolean semantics and cache-tag matching are
tracked in [Data Model](../design/data-model.md) and [Render Layer](../design/render-layer.md).

## 6. Rendering, htmx fragments & caching

- **Browser vs. edge cache headers:** `fogblog blog` separates browser freshness from CDN
  edge caching. Cacheable HTML and Atom responses emit short/revalidating browser headers
  (`Cache-Control: public, max-age=0, must-revalidate` + `ETag`) alongside long edge TTLs
  (`CDN-Cache-Control: public, max-age=...`) and `Cache-Tag` headers. This prevents stale
  pages sticking in visitor browsers after an edit while still serving traffic from the CDN
  edge, and gives non-Cloudflare self-hosters accurate conditional `304` revalidation.
- **Cache-Tag invalidation:** post pages and retired-slug `301`s emit the post's cache tag;
  feed, author, and subfeed pages emit their collection tag. On publish, edit, slug change,
  or unpublish, the worker purges the **union of pre-change and post-change** affected tags
  (so removing a tag or changing an author still purges collections that previously listed
  the post). Note: Cloudflare does **not** cache HTML or partition by arbitrary `Vary`
  headers by default; deployments using Cloudflare edge caching require explicit Cache Rules
  (`Eligible for cache` + `Vary` on `HX-Request`), which `fogblog bootstrap` / deployment
  docs must surface clearly.
- **Search & tag-query caching:** free-text `/search?q=...` emits `Cache-Control: no-store`.
  Whether pure single-tag queries (`/search?tag=<known-tag>` with no `q`) should emit
  `Cache-Tag` and edge-cache like subfeeds is an `open` optimization in
  [Render Layer](../design/render-layer.md).
- **Zero-cookie public origin:** `fogblog blog` sets **no cookies** and loads no third-party
  assets. `localStorage` is untouched unless a visitor explicitly toggles a client-side
  preference. Deployment docs must warn Cloudflare operators to leave edge cookie/script
  injection features (Bot Fight `__cf_bm`, Email Address Obfuscation, Turnstile challenges
  on public routes) disabled to preserve zero-cookie compliance.
- **htmx fragment contract & cache safety:** routes that support progressive htmx swaps
  inspect `HX-Request` and **must** emit `Vary: HX-Request`. To prevent CDN cache poisoning,
  a cacheable public URL may have **at most one** `HX-Request` fragment representation (it
  must never vary output silently on `HX-Target` or `HX-Source` without a distinct URL or
  query parameter).
- **Authenticated preview isolation:** `fogblog console` renders live and draft previews on
  the console origin behind session auth using the `Render` library. Because previews run on
  the privileged console origin, preview containers **must** carry `hx-ignore` (disabling
  htmx attribute processing inside rendered post content) alongside strict HTML/CSP rules so
  author-entered markup cannot trigger authenticated console requests.

## 7. Media pipeline

Media assets are referenced by stable UUIDv7 asset IDs (concisely encoded in URLs/tokens);
revision snapshots pin the assets they reference (plus explicit `hero_asset_id` on
posts/revisions for `og:image` and cards).

1. **Staging upload:** when backed by S3-compatible storage, `fogblog console` issues a
   short-lived presigned `PUT` URL to a **private/staging prefix** (requiring bucket CORS for
   the console origin) plus an upload-completion callback; when backed by local-filesystem
   `ObjectStore`, `fogblog console` accepts the authenticated upload stream directly into
   staging. Raw uploads are **never** publicly readable before EXIF/GPS stripping finishes.
2. **Validation & processing (`fogblog worker`):** verifies magic bytes and image dimensions,
   strips EXIF/GPS/XMP metadata, extracts intrinsic `width`/`height` (preventing layout
   shift), and transcodes responsive web renditions plus a broadly compatible fallback image.
3. **Reference tracking & GC:** freshly uploaded assets receive a staging grace lease so
   background orphan GC cannot sweep media mid-draft before a post revision is saved; once
   past the grace window, an asset is collected only when unreferenced by any post, working
   draft, or retained revision.

The exact codec/animation matrix (WebP, AVIF, JPEG-XL, HEIC, GIF), responsive width
breakpoints, Linux C-library sandboxing/memory bounds, Markdown media reference syntax, and
public serving URLs are `open` in [Media Pipeline](../design/media-pipeline.md).

## 8. Authentication, sessions & authorization

- **Console-only sessions:** email + password (`argon2id`) authenticated exclusively on
  `fogblog console`. Server-side sessions stored in Postgres with ~12h idle expiry, rolling
  renewal, and `Secure; HttpOnly; SameSite=Lax` cookies (`__Host-` prefix over HTTPS).
  Password changes revoke all other active sessions for that user.
- **Step-up re-authentication:** destructive or high-blast-radius actions—deleting a post,
  changing a published slug, user/role administration, and toggling an ActivityPub actor
  kill-switch—require a recent password verification timestamp on the session.
- **Dual-mode CSRF protection:** all state-changing console requests enforce `Origin` /
  `Sec-Fetch-Site` validation plus a synchronizer CSRF token accepted via **both** a request
  header (configured once on the console shell via htmx 4's explicit
  `hx-headers:inherited`) and a hidden `<input>` field on standard `<form>` elements.
- **htmx 4 status contract:** because htmx 4 swaps `4xx` and `5xx` responses by default, the
  console shell must explicitly configure `hx-status` / `HX-Retarget` rules so `401`
  (expired session → `HX-Redirect` to login), `403` (step-up modal or permission banner),
  `429`, and `5xx` responses never morph error pages into an inline preview pane or autosave
  badge.
- **Invites & recovery:** admins invite staff or trigger password resets via one-time,
  short-TTL hashed tokens delivered through `Mailer` (or copied directly / generated via
  `fogblog bootstrap` CLI when `Mailer` is unconfigured). TOTP and WebAuthn passkeys are
  **post-v1**; session schema reserves MFA state.

## 9. ActivityPub federation

FogBlog implements ActivityPub as a one-way publish/follow broadcast channel:

- **Distinct endpoint namespace:** ActivityPub JSON-LD resources live under a dedicated URL
  prefix (`/activitypub/*` on `fogblog blog` by default, or on a standalone hostname via
  `fogblog activitypub`) rather than via `Accept` content negotiation on `/post/<slug>`.
  Object and activity IDs use opaque, non-slug identifiers so editing a post's permalink
  slug never breaks federated object identity. HTML post pages emit `<link rel="alternate"
  type="application/activity+json">` for discovery.
- **Actors & `ActivityPubSigner` (no private keys in Postgres):** per-author actors (with
  potential whole-blog or subfeed actors flagged `open` in
  [ActivityPub](../design/activitypub.md)) are discovered via `/.well-known/webfinger`.
  Signing and public-key advertisement sit behind an `ActivityPubSigner` protocol backed by
  `swift-configuration` secrets (or an external KMS signer) rather than storing private keys
  in Postgres—on a single-tenant server, local actors can advertise a shared deployment
  keypair (or overlapping active/retiring key ring during rotation) under each actor's
  `<actor-id>#main-key` fragment. Inbound mutating inbox activities verify HTTP Signatures +
  body digests; `Follow` and `Undo(Follow)` are processed automatically subject to
  site-wide and per-actor domain/actor blocklists and per-actor kill-switches.
- **Two-stage transactional fan-out & `sharedInbox`:** publishing a post **never** inserts
  $N$ per-follower rows inside the user-facing HTTP transaction. Instead, the publish
  transaction atomically updates `published_revision_id`, writes **`cdn.purge ×1`**, and
  writes **`ap.fanout ×1`**. `fogblog worker` claims `ap.fanout`, resolves active followers,
  deduplicates target endpoints by `endpoints.sharedInbox`, and enqueues bounded per-inbox
  delivery jobs with exponential backoff and dead-lettering.
- **Outbound SSRF defense:** every federation HTTP client (actor/key lookup and inbox
  delivery) resolves DNS inside a custom transport hook that blocks loopback, RFC 1918,
  CGNAT, IPv6 ULA/link-local, and cloud metadata (`169.254.169.254`) addresses, preventing
  DNS-rebinding SSRF against internal cluster services.

```mermaid
flowchart LR
  P["Author clicks Publish\n(console POST)"] --> TX["ONE Postgres transaction\n1. write revision (UUIDv7)\n2. set published_revision_id\n3. enqueue cdn.purge ×1\n4. enqueue ap.fanout ×1"]
  TX --> W["fogblog worker\n(short lease claim)"]
  W -->|purge union of tags| CF[Cloudflare / CachePurger]
  W -->|dedupe by sharedInbox| D["enqueue ap.deliver ×M\n(M unique inboxes ≪ N followers)"]
  D -->|signed HTTP POST\n+ SSRF guard| FI[Remote Fediverse inboxes]
```

## 10. Configuration, secrets & onboarding

- **Runtime config & secrets (`swift-configuration`):** all processes read configuration and
  secrets through `apple/swift-configuration` (`ConfigReader` + `SecretsSpecifier`),
  supporting environment variables, mounted secret files, and custom secret providers
  (Postgres DSN, `ObjectStore` backend & credentials, `CachePurger` Cloudflare token/zone,
  `Mailer` credentials, `ActivityPubSigner` key material, and canonical hostnames). No
  unauthenticated web setup wizard is ever exposed on the network, and **zero reversible
  secrets** live in Postgres in v1.
- **`fogblog bootstrap` CLI:** handles first-run database seeding (site title, initial admin
  account or one-time setup link) and can generate federation signing key material plus
  starter configuration/secret manifests (`.env`, Compose override, Kubernetes
  `Secret`/`ConfigMap`, or cloud secret-provider templates) tailored to the deployment
  target.
- **Backups:** Postgres and `ObjectStore` backup/snapshot policies are an infrastructure
  responsibility (managed Postgres + S3/volume backups); no custom backup scheduler lives in
  `fogblog`.

## 11. v1 scope cut line

### In v1 (`v1`)

- Zero-cookie SSR public site, server-side syntax highlighting, and `Cache-Tag` CDN
  invalidation (`CachePurger`)
- Console (`fogblog console`): htmx 4 fragment UI, custom-element Markdown editor, working
  drafts on published posts, authenticated draft preview, revision diff/restore
- Scheduled publishing with cancellation/rescheduling
- Users, roles (`author`/`editor`/`admin`), step-up re-auth, `Mailer`-backed invites/resets
  with CLI/link fallback, and `fogblog bootstrap`
- Media pipeline: S3-compatible + local-FS `ObjectStore`, private staging, EXIF/GPS
  stripping, responsive variants, revision-pinned asset GC
- Atom feeds (default, per-author, subfeeds) with RFC 5005 paging + cursor-paginated HTML
  archives
- Postgres FTS search + `/search?tag=` browsing
- ActivityPub publish/follow federation (`sharedInbox` fan-out, HTTP signatures, blocklists,
  kill-switch, optional standalone `fogblog activitypub`)
- Structured observability (`swift-log`, `swift-metrics`, OTLP tracing; `otel-lgtm` in
  dev/CI) with zero `User-Agent` logging and configurable client-IP security logging
- Multi-stage container image, Compose + baseline K8s manifests, GitHub Actions CI +
  Playwright E2E

### Deferred (`post-v1`, seams reserved)

- Recipe authoring UI and `schema.org/Recipe` JSON-LD presentation (`kind` column reserved)
- Asciidoc renderer (behind `ContentRenderer`)
- Public revision permalinks (`/post/<slug>/rev/<id>` URL space reserved)
- TOTP and WebAuthn passkey MFA
- Webmentions, email newsletters, and file-based HTML template themes

### Permanently out of scope (`never`)

- Local reader comments
- Visitor tracking, analytics, or third-party scripts on the public origin
- Multi-tenancy (`blog_id`)
- Full social-network ActivityPub (inbound replies/Notes timelines, DM/chat, remote timeline
  browsing)
