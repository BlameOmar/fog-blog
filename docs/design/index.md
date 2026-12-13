# Design Hub

> status: **living** · updated: 2026-12-13

Downstream subsystem specifications governed by the
[Architecture Overview](../architecture/overview.md). Every subsystem has its own Markdown
and HTML sibling pair under `docs/design/` so architectural constraints, wireframes, and
`open` design questions live in the exact document that will grow into the implementation
spec.

## Subsystem Documents

| Document | Status | Queue | Owns |
|---|---|---|---|
| [Data Model](data-model.md) | **brief** | **next** | Postgres tables, indices, UUIDv7 & string-encoding conventions, working-draft vs. `published_revision_id`, `post_slug`, FTS, asset references, expand/contract migrations (`Store`) |
| [Jobs & Worker](jobs-worker.md) | **brief** | **next** | Lease-based `JobQueue`, crash reaper, queue isolation, scheduled publishing, retry/DLQ, outbound SSRF guard, `Mailer` dispatch (`Jobs`, `fogblog worker`) |
| [Console Surface](console-surface.md) | **brief** | **next** | `fogblog console` routes, htmx 4 fragment & non-2xx status contract, RBAC matrix, CSRF + step-up re-auth, backend-agnostic upload endpoints, admin ops views |
| [Console UI](console-ui.md) | **draft** | — | Console IA, screen wireframes, `<fog-editor>` custom-element architecture, browser prototype gates, conflict & media-library UX (`web/`) |
| [Render Layer](render-layer.md) | **brief** | **planned** | `Template` DSL, Markdown AST & SSR syntax highlighting, Atom paging, browser vs. CDN caching, single-tag query caching, CSP & SEO (`Render`, `fogblog blog`) |
| [Media Pipeline](media-pipeline.md) | **brief** | **planned** | S3 + local-FS `ObjectStore` flows, staging & EXIF/GPS stripping, codec/width matrix, Linux image toolchain & sandboxing, media syntax & serving URLs |
| [ActivityPub](activitypub.md) | **brief** | **planned** | Author + blog/subfeed actors, `Article` vs. `Note` representation, `Update`/`Delete` lifecycle, `sharedInbox` fan-out, HTTP Signatures & Authorized Fetch (`ActivityPub`) |

## Design dependency order

```mermaid
flowchart LR
  OV[Architecture Overview] --> DM[Data Model]
  OV --> JW[Jobs & Worker]
  DM --> CS[Console Surface]
  JW --> CS
  CS --> CUI[Console UI]
  DM --> RL[Render Layer]
  DM --> MP[Media Pipeline]
  JW --> MP
  RL --> MP
  DM --> AP[ActivityPub]
  JW --> AP
  RL --> AP
```

`Data Model` and `Jobs & Worker` lock the storage and asynchronous execution primitives
first; `Console Surface` and `Render Layer` define the HTTP/htmx and HTML rendering
contracts on top; `Console UI`, `Media Pipeline`, and `ActivityPub` plug into both.

## Cross-cutting rules for design specs

1. **Markdown/HTML parity:** every page under `docs/design/` is a `.md`/`.html` sibling
   pair sharing `<nav class="site">` and `../assets/docs.css`. Flow/dependency diagrams use
   Mermaid in `.md` and blueprint SVGs in `../assets/diagrams/` in `.html`; UI mockups live
   as blueprint SVGs referenced from both.
2. **Explicit `open` markers:** never paper over an unresolved protocol edge case, browser
   quirk, or operational limit with confident prose. Tag it `open` inline with the concrete
   options and risks until settled.
3. **Promote status honestly:** a document moves from **brief** → **draft** once concrete
   schemas/routes/flows are written, and from **draft** → **settled** only when zero `open`
   questions remain in the file.
