# Render Layer

> status: **brief** · queue: **planned** · updated: 2026-12-13

HTML template DSL, Markdown-to-HTML pipeline, server-side syntax highlighting, Atom feeds,
HTTP caching headers, progressive-enhancement htmx swaps, SEO metadata, and Content Security
Policy (`Render` target and `fogblog blog`).

## Scope & responsibilities

- `Template` protocol and Swift result-builder HTML DSL (full-page shell + layout-less
  fragment rendering)
- `ContentRenderer` protocol, Markdown parser/AST pipeline, HTML sanitization, and
  server-side syntax highlighting
- Public page renderers: home/archive feeds, subfeeds, author profiles, post pages, and
  `/search`
- Atom feed serializer (`/feed.atom`, `/feed/<slug>.atom`, `/user/<username>/feed.atom`)
  with RFC 5005 paging
- Cache control (`Cache-Control`, `CDN-Cache-Control`, `ETag`, `Cache-Tag`, `Vary`) and
  Cloudflare Cache Rule requirements
- SEO/social metadata (`og:*`, canonical `<link>`, Atom & ActivityPub `<link rel="alternate">`)
  and zero-cookie Content Security Policy

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Zero-cookie, zero-tracking public origin:** `fogblog blog` never emits `Set-Cookie`,
   loads no third-party scripts/fonts/stylesheets, and never logs `User-Agent` or
   fingerprinting request headers (client IP logging is scoped strictly to cybersecurity and
   configurable via `swift-configuration`).
2. **Server-side syntax highlighting:** code blocks are highlighted during server rendering
   (not via lazy client-side JS), guaranteeing identical JS-off rendering, zero FOUC, and
   highlighted code inside Atom and ActivityPub HTML payloads.
3. **Split browser vs. CDN cache headers:** cacheable responses pair revalidating browser
   headers (`Cache-Control: public, max-age=0, must-revalidate` + `ETag`) with long edge
   TTLs (`CDN-Cache-Control`) and `Cache-Tag` invalidation, purging the union of pre-edit
   and post-edit affected tags on change.
4. **Single-fragment `Vary: HX-Request` safety:** any cacheable public route supporting htmx
   swaps emits `Vary: HX-Request` and returns at most **one** fragment shape per URL—never
   varying output on `HX-Target` or `HX-Source` without a distinct URL/query parameter.

## Open design questions & concerns

1. **open** **Markdown parser & server-side highlighter selection:** Choose the concrete
   Swift Markdown parser (e.g. `swift-markdown` / `cmark-gfm` extensions for tables,
   footnotes, task lists, heading IDs) and the server-side syntax highlighting library (e.g.
   Swift tree-sitter bindings, Splash, or bundled grammar tokenizer):
   - Evaluate Linux container build complexity, supported language grammars, execution latency
     on large posts (and whether rendered HTML or tokenized AST is cached on
     `post_revision`), and dual CSS class output (theme-aware CSS custom properties on web
     pages vs. semantic `<pre><code>` fallback in Atom/ActivityPub readers that strip `<style>`).
   - Define the raw-HTML policy in Markdown (disallow raw HTML by default vs. strict
     allowlist sanitizer so console previews and federated outputs remain XSS-safe).
2. **open** **Edge-caching known single-tag queries (`/search?tag=<tag>`):** Tag chips route
   to `/search?tag=<tag>` with no separate `/tag/...` URL. While free-text `/search?q=...`
   must send `Cache-Control: no-store`, explore making **pure single-tag queries** (`q`
   absent/empty, single `tag` parameter, and `<tag>` exists in Postgres) CDN-cacheable:
   - Emit `CDN-Cache-Control` + `Cache-Tag` (`tag:<normalized>`, plus cursor pagination
     support) when the tag exists, so clicking tag chips on popular posts achieves edge
     cache hits.
   - Keep `Cache-Control: no-store` (or short negative TTL) when `<tag>` does not exist or
     multiple arbitrary query params are passed, preventing cache-key exhaustion from
     random query strings.
3. **open** **Pagination cursors, Atom RFC 5005 paging & `Cache-Tag` limits:**
   - Specify the opaque or structured query parameter for exclusive keyset cursors
     (`(published_at, post_id) < cursor`, e.g. `?before=<cursor-token>`) and ensure progressive
     htmx `"load older"` links use a URL/query shape that cannot collide in CDN cache with
     full-page or boosted navigation requests.
   - Specify RFC 5005 Atom `<link rel="next">` / `<link rel="first">` semantics (sliding
     cursor pages vs. stable archive pages).
   - Define the exact `Cache-Tag` naming grammar (`post:<id>`, `feed:home`, `author:<id>`,
     `subfeed:<id>`, `tag:<slug>`) and verify batch sizing against Cloudflare's max
     `Cache-Tag` header length and purge-API rate/tag-count limits per plan tier.
4. **open** **Cloudflare Cache Rule & `Vary` provisioning contract:** Because Cloudflare
   bypasses HTML caching by default and requires an explicit Cache Rule to cache HTML *and*
   honor `Vary: HX-Request`, specify the exact rule expressions required (and ensuring
   `fogblog bootstrap` config output / operator docs warn that enabling `Cache Everything`
   *without* `Vary: HX-Request` will serve layout-less fragments to visitors).
5. **open** **Public CSP, SEO & deferred `schema.org/Recipe` seam:** Define the exact
   `Content-Security-Policy` header for `fogblog blog` (e.g. `default-src 'none'`,
   self-hosted styles/scripts/images, htmx compatibility without `'unsafe-eval'` /
   `'unsafe-inline'`, using `hx-csp` or strict external scripts), `og:image` fallback rules
   when a post has no `hero_asset_id`, and how post-v1 `schema.org/Recipe`
   `<script type="application/ld+json">` slots into `<head>` cleanly under CSP.
6. **open** **Configurable security IP logging & deployment-aware OOB posture:** Client IP
   logging is required for cybersecurity (bad-actor attribution, abuse/DDoS triage,
   `fail2ban`), while `User-Agent` should never be logged. Specify:
   - The `swift-configuration` knob(s) controlling client IP inclusion in structured logs and
     OTLP trace attributes (e.g. `enabled`, `disabled`, or logging IPs only on rate-limit /
     `4xx` / security events).
   - Trusted-proxy CIDR validation for `CF-Connecting-IP` / `X-Forwarded-For` so attackers
     cannot spoof IPs in security logs.
   - Out-of-the-box configuration presets per deployment topology—keeping IP logging enabled
     by default on single-VM / self-hosted setups that rely on host logs for cyber defense,
     while exploring whether edge-fronted (e.g. Cloudflare WAF) templates can omit app-level
     visitor IPs out of the box without degrading cyber-ops visibility.
