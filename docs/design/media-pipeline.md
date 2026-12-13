# Media Pipeline

> status: **brief** · queue: **planned** · updated: 2026-12-13

Upload staging, `ObjectStore` backends (S3-compatible and local filesystem), EXIF/GPS
stripping, variant transcoding, Markdown asset syntax, public serving URLs, and orphan
garbage collection (`Jobs`, `Store`, `Render`, `fogblog console`, `fogblog blog`, and
`fogblog worker`).

## Scope & responsibilities

- `ObjectStore` protocol and its two backends: S3-compatible (R2/S3/RustFS, supporting
  path-style addressing and distinct internal vs. browser-reachable presign endpoints so
  SigV4 `Host` signatures and `PutBucketCors` preflights work cleanly in Compose/CI) and
  shared local-filesystem directory
- Staging upload flow, magic-byte/dimension validation, and mandatory EXIF/GPS/XMP metadata
  removal before any public read path can access an asset
- Responsive image & animation transcoding pipeline in `fogblog worker`
- Storage key layout, immutable public serving URLs, and `<picture>` / `srcset` HTML
  generation (including intrinsic `width`/`height` for zero layout shift)
- Markdown media reference syntax and revision-pinned orphan GC sweep

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Two real `ObjectStore` backends (no no-op):** multi-node/cloud deployments use
   S3-compatible storage; single-node self-hosted deployments can use a local filesystem
   volume shared between `blog`, `console`, and `worker`.
2. **Private staging until EXIF/GPS is stripped:** raw uploads land in a non-public staging
   key/directory and are never exposed on public URLs before validation and metadata
   stripping succeed.
3. **Stable UUIDv7 asset references + staging grace lease:** posts and revisions reference
   assets by immutable UUIDv7 asset ID (concisely string-encoded in URLs/Markdown); newly
   uploaded assets hold a staging grace lease so orphan GC never deletes in-flight uploads
   before a draft revision is saved.

## Open design questions & concerns

1. **open** **Codec, animation & responsive width matrix:** Decide the exact v1 output formats
   and responsive width breakpoints (e.g. `400w`, `800w`, `1600w`, `2400w`, capped at source
   width without upscaling):
   - Evaluate browser decode coverage vs. worker CPU/RAM cost across **WebP**, **AVIF**,
     **JPEG-XL**, **JPEG**, **PNG**, and **GIF**—noting that JPEG-XL still lacks universal
     Chromium default support while **animated AVIF / animated JXL** encoding can consume
     seconds-to-minutes of CPU and gigabytes of RAM per upload.
   - Decide accepted input formats (e.g. JPEG, PNG, WebP, GIF, AVIF, plus whether **HEIC**
     input is supported in Linux containers given HEVC patent/licensing and `libheif` packaging
     constraints) and whether short animations transcode to animated WebP/MP4 loop or keep a
     strict frame/byte cap.
2. **open** **Linux container image-processing toolchain & sandboxing:** Swift has no native
   cross-platform codec library. Choose between linking `libvips` via C interop vs. invoking
   an isolated helper subprocess (`vipsthumbnail` / `ffmpeg`) inside `fogblog worker`:
   - Subprocess isolation with `rlimit` / memory caps, pixel-dimension limits (e.g. max
     64 MP / max frame count), and hard timeouts prevents a malformed image or decompression
     bomb from crashing or OOM-killing the entire `fogblog worker` process.
3. **open** **Public serving URL topology (CDN bucket vs. `fogblog blog` route):**
   - On S3/R2, derived variants can be served directly from a public bucket/CDN custom domain
     (e.g. `media.blog.example.com/<asset-id>/<variant>`) with `Cache-Control: public,
     max-age=31536000, immutable`.
   - On local-filesystem `ObjectStore` (or private S3 buckets without a separate media
     domain), `fogblog blog` must serve `/media/<asset-id>/<variant>` (streaming files with
     `immutable` headers so Cloudflare or a local reverse proxy caches them).
   - Decide whether `/media/...` relative/canonical URLs are used everywhere (with optional
     CDN base-URL prefix in `Render`) so switching between local-FS and S3/R2 never breaks
     URLs or federated HTML.
4. **open** **Markdown media syntax & authoring metadata:** The Console UI wireframe uses
   `![alt](media://<asset-id>)` as a placeholder. Decide the canonical Markdown syntax (custom
   `media://` URI scheme vs. `/media/<asset-id>` path), how optional `<figure>` captions,
   intrinsic dimensions, and focal-point/crop hints for `hero_asset_id` (`og:image` 1.91:1
   cards) are represented, and how RSS/Atom and ActivityPub renderers expand relative or
   `media://` references into absolute HTTPS URLs (using fallback JPEG/PNG for `og:image` and
   conservative feed clients).
5. **open** **Async processing states & publish-before-ready behavior:** Define what happens
   when an author drops an image into the editor and previews or hits **Publish** before
   `fogblog worker` finishes generating all variants:
   - Does `console` preview serve a stripped quick preview or processing placeholder?
   - Does **Publish** block/warn while referenced assets are still `pending`/`processing`, or
     render a stripped original fallback and automatically enqueue a `cdn.purge` for
     referencing posts when `media.process` transitions to `ready`?
   - What happens to raw staging blobs after processing completes (delete raw EXIF-bearing
     upload immediately vs. retain stripped lossless master for future format re-encoding)?
