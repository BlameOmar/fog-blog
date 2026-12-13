# FogBlog Documentation

> status: **living** · updated: 2026-12-13

Cloud-native mini-blog — Swift + Hummingbird backend, zero-tracking SSR public site, htmx
authoring console, Atom syndication, and ActivityPub federation.

> **Doc format:** every page is a Markdown/HTML sibling pair with no build step. The
> Markdown file is canonical (GitHub-readable, with Mermaid diagrams); the sibling `.html`
> file is the browsable presentation, embedding shared blueprint SVGs under
> `assets/diagrams/`. Keep prose, status badges, navigation links, and diagrams in lockstep
> whenever a page changes.

## Core Pages

- [System Overview](architecture/overview.md) (**draft**) — single binary, service roles
  (`blog`, `console`, `worker`, optional `activitypub`), Postgres-centric data & job plane,
  technology stack, content/working-draft model, routes, caching, media, auth, ActivityPub,
  12-factor configuration, and the v1 scope cut line.
- [Design Hub](design/index.md) (**living**) — index and dependency order for the seven
  subsystem design specs:
  - [Data Model](design/data-model.md) (**brief** · next)
  - [Jobs & Worker](design/jobs-worker.md) (**brief** · next)
  - [Console Surface](design/console-surface.md) (**brief** · next)
  - [Console UI](design/console-ui.md) (**draft**)
  - [Render Layer](design/render-layer.md) (**brief** · planned)
  - [Media Pipeline](design/media-pipeline.md) (**brief** · planned)
  - [ActivityPub](design/activitypub.md) (**brief** · planned)
- [Glossary](glossary.md) (**living**) — project vocabulary: document statuses, work-queue
  markers, services, technologies, and domain terms.

## The system at a glance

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

One container image and one `fogblog` executable expose distinct HTTP service roles plus a
background worker draining the transactional Postgres job queue.

## How to use these docs

- **On GitHub / in editors:** read the canonical `.md` files; Mermaid diagrams render
  natively.
- **In a browser:** open any `.html` sibling directly (`file://` works; light/dark theme
  follows system preferences).
- **Local static server (optional):** `python3 -m http.server -d docs` for relative-link
  verification.
- **Sync discipline:** edit Markdown first, then mirror text, badges, `updated` date,
  `<nav class="site">` entries, and Mermaid ↔ `assets/diagrams/*.svg` plates into the `.html`
  sibling. Every `open` marker must state the concrete risk or tradeoff to resolve rather
  than hand-waving an undecided mechanism as settled.
