# ActivityPub

> status: **brief** · queue: **planned** · updated: 2026-12-13

ActivityPub federation protocol, actor topology, WebFinger discovery, object representation,
inbox/outbox state machines, HTTP Signatures, and moderation controls (`ActivityPub` target,
`fogblog blog`, optional `fogblog activitypub`, and `fogblog worker`).

## Scope & responsibilities

- WebFinger (`/.well-known/webfinger`) discovery on the public blog domain
- Actor JSON-LD documents, inbox/outbox collections, `sharedInbox` support, and key rotation
- Outbound activity construction, `ap.fanout` `sharedInbox` deduplication, and signed
  `ap.deliver` worker execution
- Inbound activity signature verification (`Follow`, `Undo`, `Delete` actor cleanup) and
  replay/idempotency protection
- Moderation controls: site-wide and per-actor domain/actor blocklists, plus per-actor
  kill-switches

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Publish/follow broadcast only:** FogBlog does not ingest, store, or display remote
   replies (`inReplyTo`), likes, or boosts. Unhandled inbound activity types are ignored
   cleanly (`202 Accepted` or `200 OK` after signature/blocklist checks as appropriate)
   without creating social-server moderation burden.
2. **Dedicated endpoint prefix & opaque object IDs:** ActivityPub JSON-LD resources live
   under `/activitypub/*` on `fogblog blog` by default, or on a dedicated hostname served by
   `fogblog activitypub` (which disables `/activitypub/*` on `fogblog blog` while keeping
   WebFinger on the blog handle domain). Object IDs use immutable concisely encoded UUIDv7s
   rather than mutable post slugs.
3. **Two-stage asynchronous fan-out:** publishing commits a single `ap.fanout` job; the
   worker deduplicates follower targets by `endpoints.sharedInbox` before enqueuing
   per-inbox HTTP deliveries.
4. **`ActivityPubSigner` (no private keys in Postgres) & SSRF-hardened fetches:** signing
   and public-key advertisement sit behind an `ActivityPubSigner` protocol backed by
   `swift-configuration` secrets (or external KMS), keeping private keys out of Postgres;
   all remote actor/key fetches and inbox POSTs pass through the outbound SSRF IP filter.

## Open design questions & concerns

1. **open** **Actor topology — per-author + whole-blog & subfeed actors:** Overview commits
   to per-author actors (`@<username>@<blog-host>`), and readers often also want to follow an
   **entire multi-author blog** (`@blog@...`) or a **topic subfeed** (`@<subfeed>@...`):
   - Evaluate how whole-blog and subfeed actors should work in ActivityPub: `Application` /
     `Service` actor publishing `Announce` boosts of the author's object (preserving author
     attribution and allowing Mastodon to deduplicate when a reader follows both the author
     and the blog!) vs. `Group` actor (FEP-1b12) vs. direct `Create` from a blog actor.
   - Define handle namespace rules so usernames, subfeed slugs, and a site-wide blog handle
     cannot collide in WebFinger (`acct:<handle>@<blog-host>`).
2. **open** **Object representation (`Article` vs. `Note` teaser) across Fediverse clients:**
   - Mastodon currently renders incoming `Article` objects as a title/summary link card
     pointing back to `/post/<slug>`, whereas it renders `Note` objects inline in timelines
     (and other servers like Pleroma, Akkoma, Misskey, and Read.as handle `Article` HTML
     differently).
   - Decide whether FogBlog federates canonical `Article` objects (driving readers to the SSR
     blog post with full typography and syntax highlighting, attaching `hero_asset_id` as
     `image`), `Note` announcements with summary + permalink, or makes representation
     configurable per blog/subfeed.
   - Specify HTML subsetting for federated `content` (expanding relative/asset URLs to
     absolute HTTPS fallback images and stripping interactive attributes).
3. **open** **Post & actor lifecycle state machine (`Update`, `Delete`, kill-switch):**
   - **Edits:** when `published_revision_id` advances on an already-published post, emit
     signed `Update` activities to followers (`updated` timestamp).
   - **Unpublish vs. permanent delete:** decide whether unpublishing a post back to `draft`
     federates `Delete` (leaving a `410 Gone` `Tombstone` at the AP object URL—and if
     republished later, whether it gets a fresh AP object ID since remote servers cache
     `Tombstone` permanently!).
   - **Kill-switch semantics:** clarify what toggling an actor's kill-switch does. Sending
     `Delete(Actor)` across the Fediverse causes Mastodon to **permanently and irreversibly**
     purge the actor and all follower relationships; a reversible pause/disable switch must
     instead halt outbound fan-out and reject inbound `Follow`s (`403`/`404`) without sending
     `Delete(Actor)`, reserving `Delete(Actor)` for explicit permanent actor removal.
4. **open** **URL paste-into-search discovery without content negotiation:** Overview avoids
   `Accept: application/activity+json` negotiation on `/post/<slug>` (which would require
   `Vary: Accept` on Cloudflare HTML cache). Verify how Mastodon and major Fediverse servers
   behave when a user pastes `https://blog.example.com/post/harbour-lights` into search:
   - Test whether `<link rel="alternate" type="application/activity+json" href="...">` on
     `/post/<slug>` is followed by Mastodon's search resolver, or whether `fogblog blog` needs
     a narrow Cloudflare/origin rule redirecting `Accept: application/activity+json`
     (`302` to `/activitypub/objects/<id>`, cached separately or bypassed only for AP MIME
     types).
5. **open** **`ActivityPubSigner` key topology, rotation & KMS/secret backends:**
   - **Shared deployment keypair vs. derived per-actor keys:** Fediverse verifiers (including
     Mastodon) require each actor JSON document to publish its key under `<actor-id>#main-key`
     with `owner`/`controller` equal to `<actor-id>`, **not** that distinct actors on the
     same single-tenant server have distinct public-key bytes. Sharing one RSA deployment
     keypair from `swift-configuration` across local actors (authors, blog/subfeeds, and the
     instance actor) avoids storing keys in Postgres, allows runtime author/subfeed creation
     with zero secret re-provisioning, and avoids expensive runtime RSA key generation.
     Verify whether any target Fediverse implementation breaks on shared `publicKeyPem`, and
     whether Ed25519 `Multikey` entries (`assertionMethod`, FEP-521a) should also be
     advertised (either shared or deterministically derived per actor via
     `HKDF-SHA256(seed, actorId)`).
   - **Zero-downtime key rotation:** replacing an actor's key in one step causes Mastodon to
     treat it as a potential identity takeover (`RefollowWorker`). Specify a 2-key ring in
     `swift-configuration` (`active` + optional `retiring` key) plus an `Update(Actor)`
     broadcast job so old and new keys overlap cleanly during rotation, and evaluate whether
     `ActivityPubSigner` needs async signing hooks so cloud KMS `Sign` APIs slot in without
     exposing private key bytes to app memory.
6. **open** **HTTP Signatures (`draft-cavage` vs. RFC 9421) & Authorized Fetch:**
   - Specify exact outbound/inbound signature header coverage (`(request-target)`, `host`,
     `date`, `digest` SHA-256 on POST bodies for `draft-cavage` RSA, plus RFC 9421 HTTP
     Message Signatures).
   - Support **Authorized Fetch (Secure Mode)**: remote instances with Authorized Fetch
     enabled reject unsigned `GET` requests when FogBlog fetches an actor document to verify
     an inbound `Follow`. Specify a dedicated instance-level signing actor (e.g.
     `/activitypub/instance-actor`) used to sign all outbound actor/key `GET` fetches without
     causing recursive verification loops.
   - Specify remote actor public-key cache TTLs and single-refetch-on-mismatch behavior
     (handling remote key rotation safely with rate limits).
