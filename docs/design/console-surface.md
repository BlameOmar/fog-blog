# Console Surface

> status: **brief** · queue: **next** · updated: 2026-12-13

HTTP route inventory, htmx 4 fragment & error contracts, role-based access control (RBAC),
authentication/CSRF/step-up middleware, and upload endpoints for `fogblog console`.

## Scope & responsibilities

- Complete route table for `fogblog console`: auth, post list, draft editor, live preview,
  revision history/diff/restore, media library & upload/presign, subfeed management, team &
  invitations, federation blocklists/kill-switches, and job/DLQ operational views
- htmx 4 request/response contract: full-page shell vs. `HX-Request` fragments, `<hx-partial>`
  multi-region updates, and `hx-status` / `HX-Retarget` / `HX-Redirect` behavior
- Session lifecycle, dual-mode CSRF validation (`hx-headers:inherited` + hidden `<input>`),
  login rate limiting, and step-up password verification flow
- RBAC enforcement matrix across `author`, `editor`, and `admin`

## Fixed architectural constraints

From [Architecture Overview](../architecture/overview.md):

1. **Strict origin & `Host` isolation:** `fogblog console` serves only console routes on its
   configured hostname (`console.blog.example.com` in prod), rejecting mismatched `Host`
   headers; session cookies use `Secure; HttpOnly; SameSite=Lax` (`__Host-` prefix on HTTPS)
   and never scope to the parent blog domain.
2. **Explicit htmx 4 inheritance & CSRF:** htmx 4 does not inherit attributes implicitly.
   Shell-level headers must use `hx-headers:inherited`, and every mutating route must also
   accept a hidden form CSRF field plus check `Origin` / `Sec-Fetch-Site` so non-htmx `<form>`
   submissions work identically.
3. **Explicit non-2xx swap control:** htmx 4 swaps `4xx`/`5xx` responses by default. Console
   routes and templates must explicitly govern non-2xx targets so auth/server errors never
   swap into inline preview or status fragments.
4. **Preview isolation:** draft and live preview responses rendered on `fogblog console` are
   wrapped in an `hx-ignore` boundary with strict sanitization/CSP so post markup cannot
   issue authenticated console requests.

## Open design questions & concerns

1. **open** **Route & fragment inventory:** Enumerate every console URL, HTTP method,
   expected swap target, and `<hx-partial>` side-band update (e.g., updating `"Saved just
   now"`, the revision list, and `baseRevision` hidden state in one save response without
   resetting editor caret/undo state). Verify when `HX-Request` vs. `HX-Request-Type`
   (`"full"` vs. `"partial"`) distinguishes top-level boosted navigation from local panel
   swaps.
2. **open** **Non-2xx error & session-expiry UX contract:** Define exact status codes and
   htmx headers for every failure class:
   - `401 Unauthorized` (session expired mid-edit): returning `HX-Redirect: /login` on a
     background autosave or preview request would wipe unsaved editor buffer text unless
     handled cleanly (e.g. modal re-login prompt or client draft preservation—coordinate
     with [Console UI](console-ui.md)).
   - `403 Forbidden` (missing role vs. expired step-up window): how step-up challenge
     prompts in-place (`HX-Retarget` modal) and replays or resumes the gated action.
   - `409 Conflict` (`baseRevision` mismatch): fragment format returning remote vs. local
     diff options without clobbering the author's buffer.
   - `422 Unprocessable Entity`: field-level metadata rail validation errors.
   - `429` / `5xx` (including reverse-proxy HTML 502/503 pages): preventing raw proxy error
     documents from swapping into page regions (`hx-status:5xx` / `htmx:response:error`
     banner handler).
3. **open** **RBAC permission matrix & cross-author attribution:** Define exact permissions
   for `author`, `editor`, and `admin`:
   - Can an `author` publish and schedule their own posts directly, or only save working
     drafts?
   - When an `editor` or `admin` edits and publishes an update to another author's post,
     does the post keep its original author (and sign ActivityPub `Update` via the original
     author's actor), or support co-authors / editor attribution?
   - Who can create/edit subfeeds, manage shared Media Library assets, view dead-lettered
     jobs, or edit per-author vs. site-wide ActivityPub blocklists?
   - What is the offboarding lifecycle when an admin deactivates or deletes a staff user
     who owns published posts and an active ActivityPub actor?
4. **open** **Backend-agnostic upload contract (`ObjectStore` S3 vs. local FS):** Overview §3
   supports both S3-compatible storage (presigned direct `PUT`) and local-filesystem storage
   (no external S3 endpoint). Design a unified upload protocol between the upload custom
   element and `fogblog console`—e.g., `POST /media/uploads` returning `{ assetId, uploadUrl,
   method, headers, completeUrl }` where `uploadUrl` points either to presigned S3 or to an
   authenticated console `PUT /media/uploads/<id>/blob` endpoint, followed by a completion
   `POST` that enqueues `media.process` and returns an HTML fragment for the media rail.
5. **open** **Login rate-limiting & brute-force protection:** Specify how login, step-up,
   and password-reset endpoints rate-limit abusive traffic (in-memory token bucket per
   process vs. Postgres failure counters per account, avoiding account-lockout DoS against
   known admin emails, and safely extracting client IP behind Cloudflare / trusted proxies
   on `fogblog console` without trusting spoofed `X-Forwarded-For` headers).
