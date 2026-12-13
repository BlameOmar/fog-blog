# Data Model

> status: **brief** · queue: **next** · updated: 2026-12-13

Relational schema, constraints, indices, and migration rules for FogBlog's Postgres
database (`Store` target and `fogblog migrate`).

## Scope & responsibilities

- Core content tables: `post`, `post_revision`, `post_slug`, tags, and saved `subfeed`
  definitions
- Authoring state: separation between `published_revision_id` and unpublished working drafts
  / autosaves
- Media metadata: `media_asset`, derived variants, staging leases, and revision/post
  reference tracking
- Identity & access: `app_user`, roles (`author`, `editor`, `admin`), server-side sessions,
  step-up timestamps, and hashed invite/password-reset tokens
- Federation persistence: ActivityPub actors (actor metadata/handles only; signing keys live
  outside Postgres via `ActivityPubSigner`), followers, inbound idempotency, and
  domain/actor blocklists
- Queue persistence: `job` table and indices supporting `Jobs & Worker`
- Migration runner & zero-downtime expand/contract conventions

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Single-blog schema:** no `blog_id` column anywhere; a single-row `site_config` (seeded
   by `fogblog bootstrap`) holds non-secret site metadata (title, description, default
   locale/timezone). Infrastructure credentials live in 12-factor environment/secret config,
   never in Postgres.
2. **No ORM:** raw SQL encapsulated in typed `PostgresNIO` repositories; schema changes ship
   as versioned `.sql` files applied by `fogblog migrate`.
3. **DB metadata is canonical:** Markdown bodies contain no front matter. Title, summary,
   timestamps, tags, `kind` (`post` | `recipe`), and `hero_asset_id` are stored as structured
   columns on revision snapshots / posts.
4. **Published-only public reads & FTS:** public views, feeds, and the Postgres `tsvector` +
   GIN search index reflect **only** a post's current `published_revision_id`—never an
   in-progress working draft.
5. **Canonical slug invariant:** `post_slug` maps historical and current slugs to a post,
   with a partial unique index guaranteeing at most one canonical slug per post; non-canonical
   rows `301` to the canonical slug.
6. **UUIDv7 primary keys & zero reversible DB secrets:** all primary entity identifiers
   (posts, revisions, assets, users, AP actors/objects, jobs) use RFC 9562 **UUIDv7** stored
   as native 16-byte `UUID` in Postgres. Passwords (`argon2id`) and session/invite/reset
   tokens (SHA-256) are stored only as one-way hashes, while ActivityPub signing keys live
   outside Postgres behind `ActivityPubSigner` / `swift-configuration` secrets.

## Open design questions & concerns

1. **open** **Compact string encoding for UUIDv7 at URL/API boundaries:** Primary keys are
   standardized on 16-byte **UUIDv7** (`UUID` in Postgres). Decide the canonical external
   string encoding for URLs, cursors, media references, and ActivityPub object URIs—e.g.,
   **26-char Crockford Base32** over big-endian 128-bit bytes (ULID alphabet/length, case-insensitive,
   URL-safe, and preserves lexicographic time ordering!) vs. **22-char Base64url** vs.
   whether optional type prefixes (`m_01K...`, `rev_01K...`) are stripped at parse time.
2. **open** **Working-draft & autosave schema:** Define how unpublished edits on an
   already-published post are stored relative to `post_revision`. Specifically:
   - Does `post` hold both `published_revision_id` (nullable) and `draft_revision_id`
     (nullable), plus a mutable autosave buffer table—or are autosaves flagged rows in
     `post_revision`?
   - How does optimistic concurrency (`baseRevision`) interact with per-user or shared
     autosaves if an `editor` opens a post with an active `author` autosave, or if a user's
     12h session expires before committing an autosave?
   - Because Postgres generated columns (`GENERATED ALWAYS AS ... STORED`) cannot reference
     another table (`post_revision`), decide whether the FTS `tsvector` lives on
     `post_revision` (queried via join on `post.published_revision_id`) or is denormalized
     onto `post` whenever `published_revision_id` updates.
3. **open** **Timestamp & timezone model:** Authoring UI displays editable post dates and
   supports future scheduled publishing. Specify distinct `TIMESTAMPTZ` columns and rules for
   `created_at`, `first_published_at`, `published_revision_at` (or Atom `<updated>`),
   author-editable display/backdate timestamp (`displayed_at` vs. `published_at` sort key),
   `scheduled_for`, and how author/site timezone preferences format timestamps in Console and
   SSR HTML.
4. **open** **Slug validation, reserved namespaces & reassignment:** Define slug character
   rules, max length, and reserved path guards (preventing collisions with
   `/post/<slug>/rev/<id>` or internal prefixes). Decide what happens when Post B wants to
   claim a retired slug previously owned by Post A, or when a draft's slug changes before
   its first publication (draft slug edits prior to first publish should not leave permanent
   `301` tombstones).
5. **open** **Subfeed tag algebra & publish-time matching:** Subfeeds filter by tag
   include/exclude sets. Specify whether `include_tags` uses `ANY` (`OR`) or `ALL` (`AND`)
   matching (or a configurable mode), tag normalization rules (lowercase ASCII/Unicode slug,
   whitespace/punctuation rules), and how publish/edit efficiently computes the union of
   affected `subfeed` rows (for `Cache-Tag` purging and potential subfeed ActivityPub
   actors).
6. **open** **Recipe v1 schema seam:** `README.md` and Overview §4 commit to shipping the
   recipe schema seam in v1 (`kind = 'recipe'` + auto-tag `recipe`) while deferring recipe
   UI/JSON-LD presentation to post-v1. Decide whether v1 reserves only the `kind` enum/check
   constraint (adding recipe tables/columns in a post-v1 `ADD COLUMN` migration) or also
   reserves a nullable `recipe_metadata JSONB` column on `post_revision` now.
7. **open** **Asset reference tracking & staging lease:** Define the relational reference
   graph (`revision_asset` extracted from Markdown AST on save + `hero_asset_id` + user
   avatars) and the `staged_until` lease column on `media_asset` so orphan GC cannot delete
   newly uploaded assets before the author saves a draft revision.
8. **open** **Expand/contract migration policy (& post-v1 MFA secret seam):** With
   ActivityPub signing keys moved out of Postgres to `ActivityPubSigner` /
   `swift-configuration`, v1 stores zero reversible secrets in Postgres (note: post-v1 TOTP
   MFA would reintroduce encrypted secret material unless WebAuthn passkeys alone are used).
   Document the expand/contract `.sql` migration rules required so `fogblog migrate` never
   breaks running `blog`/`console`/`worker` replicas during a rolling deploy.
