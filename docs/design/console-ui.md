# Console UI

> status: **draft** · updated: 2026-12-13

Information architecture, screen wireframes, and the `<fog-editor>` custom-element
specification for `fogblog console` (`web/` static assets + server-rendered fragments).

## Authoring screen — first IA sketch

The primary authoring workspace pairs a structured metadata & revision rail on the left, the
body Markdown editor in the center, and a server-rendered live preview on the right, with
working-draft save and publish controls in the top action bar.

See the blueprint wireframe rendered in the HTML sibling
([console-ui.html#authoring-sketch](console-ui.html#authoring-sketch), plate at
`../assets/diagrams/console-authoring.svg`). Key architectural bindings reflected in the
wireframe:

- **Body-only Markdown:** structured metadata (`title`, `slug`, `date` with explicit
  timezone, `tags`, `kind`, `summary`, `hero`) lives exclusively in the rail; the editor
  buffer holds Markdown body prose only.
- **Working draft vs. Publish:** **Save draft** persists an unpublished revision / working
  draft without altering the live post; **Publish ▾** (publish now, publish update,
  schedule, or unpublish) advances `published_revision_id` and triggers CDN purge +
  ActivityPub fan-out.
- **Isolated production preview:** the preview pane is rendered by `fogblog console` using
  the production `Render` pipeline (including server-side syntax highlighting) inside an
  `hx-ignore` container so post content cannot execute htmx requests on the console origin.
  The `media://m-01J…` token in the wireframe is an illustrative placeholder pending
  [Media Pipeline](media-pipeline.md).

## Editor architecture (`<fog-editor>`)

> status: **draft**, gated on 3-browser prototype spike · updated: 2026-12-13

`<fog-editor>` is a dependency-free, form-associated custom element (`static formAssociated =
true` via `ElementInternals`, with synced `<input type="hidden">` fallback) marked with
`hx-morph-skip` so outer htmx morph swaps never clobber caret position or native undo
history. Because it participates natively in `<form>` serialization, exposes a `.value`
getter/setter, and dispatches standard bubbling `input` events on every text mutation, htmx
triggers such as `hx-trigger="input changed delay:400ms"` work uniformly across typing,
paste, spellcheck replacement, drag-and-drop media insertion, and toolbar actions.

### Backing surface candidates (evaluated in prototype spike)

1. **Candidate A — `plaintext-only` + syntax-highlight mirror overlay (leading proposal):**
   `<div contenteditable="plaintext-only" role="textbox" aria-multiline="true">` layered
   over an inert `<pre>` highlight mirror. Retains browser-owned text layout, native
   spellcheck squiggles, IME composition, native find, and screen-reader semantics while
   adding syntax coloring. Requires Chrome/Edge 121+, Safari 17+, Firefox 136+ (feature-detected).
2. **Candidate B — enhanced `<textarea>` custom element (low-risk fallback):** native
   `<textarea>` wrapped by `<fog-editor>` providing the exact same toolbar, keyboard
   shortcuts, list/quote continuation, paste auto-linking, drag-and-drop media uploads, and
   400ms server-rendered preview—dropping only in-buffer Markdown token coloring if overlay
   lockstep proves brittle across engines or zoom levels.
3. **Escape hatch — pre-bundled CodeMirror 6:** single vendored ESM bundle parked strictly
   for post-spike adoption only if a Tier-3 capability becomes a hard requirement.

### Named constraints for Candidate A (overlay model)

Violating any of these breaks caret/mirror alignment; they are hard requirements for
Candidate A:

1. **Flat-text DOM & mirror-only newline shim.** Pressing Enter must never insert `<div>` or
   `<br>` nodes: intercept `beforeinput` for **both** `insertLineBreak` and
   `insertParagraph` (Chromium/WebKit fire `insertLineBreak` in `plaintext-only`; Gecko
   historically differed between the two) and insert a literal `"\n"` inside a
   `white-space: pre-wrap` container. The trailing-`"\n"` height shim (`"\u200B"`) is
   appended **only inside the inert `<pre>` mirror**, never inside the editable DOM or
   serialized `.value`.
2. **Equal-advance typography.** The mirror `<pre inert aria-hidden="true">` sits at
   `inset: 0` behind the transparent-text editor inside **one shared scroll container**
   (zero scroll-sync JS). Both layers enforce identical box metrics, monospace font stack,
   `font-variant-ligatures: none; font-kerning: none; font-feature-settings: normal`, **and
   identical `font-size`, `font-weight`, and `font-style` on every token**—syntax
   highlighting uses foreground color, subtle background tint, and underline decorations
   only, because bold/italic glyph width changes break soft-wrap lockstep.
3. **Focus-restored `insertText` for native undo.** Programmatic mutations (toolbar toggles,
   list continuation, drop-inserted media tokens, search-and-replace) explicitly restore
   focus and selection range inside the editor host before calling
   `document.execCommand("insertText", false, text)` (with InputEvent/range fallback if an
   engine deprecates `execCommand`), preserving native `Cmd/Ctrl-Z` undo coalescing.

### Feature tiers

| Tier | Capabilities | Cost basis |
|---|---|---|
| **Tier 1 — Core** | Form-associated `<fog-editor hx-morph-skip>`; line-state Markdown colorizer (~300–400 LOC JS, color-only tokens, if Candidate A passes spike); live server preview (`input changed delay:400ms` → `Render` pipeline); working-draft autosave + explicit save with `baseRevision` (`409` conflict fragment); unsaved-changes guard (`beforeunload` + `htmx:confirm`); word/char/reading-time counts; paste URL over selection → `[text](url)`; list/quote continuation (`-`, `1.`, `>`); `Cmd/Ctrl-B/I/E/K` wrap toggles; `Tab` indent (with keyboard escape hatch (`Esc` / `Ctrl-M`) so keyboard-only users are never focus-trapped!); drag/drop media upload insertion | Native browser editing + htmx fragments |
| **Tier 2 — Polish** | In-editor search & replace bar; auto-paired brackets/backticks around selections; Markdown table column padding helper; heading-anchor scroll sync between editor and preview | Plain-text selection math |
| **Tier 3 — Out of scope** | Inline WYSIWYG mark hiding; multi-caret / rectangular selection; soft-wrapped line-number gutter; collaborative CRDT editing; >10k-line incremental DOM virtualization | Triggers CodeMirror 6 escape hatch if ever required |

## Open design questions & prototype gates

1. **open** **Editor prototype spike (Candidate A vs. Candidate B):** Before building
   console screens, validate a standalone `<fog-editor>` prototype across Chrome, Safari,
   and Firefox on macOS/iOS/Windows/Linux:
   - Enter, paste (CRLF normalization), and undo/redo fidelity under `insertLineBreak` /
     `insertParagraph` interception.
   - Caret and selection-band lockstep on mixed ASCII + CJK + emoji + long unwrapped URLs at
     100%, 125%, 150%, and 200% browser zoom.
   - Japanese/Chinese IME composition with live mirror updates mid-composition.
   - Keyboard accessibility (`Tab` indent vs. `Esc` focus-escape + screen-reader
     announcement under VoiceOver/NVDA).
   If any gate fails cleanly, select Candidate B (`<textarea>` backing) or CM6 rather than
   shipping fragile browser-specific shims.
2. **open** **Session-expiry & network-loss buffer protection:** If a staff user's 12h
   session expires or network drops while typing, background autosave/preview requests will
   return `401` or network error. Design client-side draft buffering (`sessionStorage` /
   `IndexedDB` keyed by post ID + revision, or inline modal re-auth without page reload) so
   in-memory prose is never lost on auth timeout.
3. **open** **One-way front-matter paste/import helper:** Since FogBlog does not store front
   matter in Markdown bodies, decide whether pasting or dropping a `.md` file starting with
   a YAML `---` block should offer a one-click prompt to populate empty metadata rail fields
   (`title`, `date`, `tags`, `summary`) and strip the front-matter block from the body.
4. **open** **Remaining console screen wireframes:** Only the authoring screen has an IA
   sketch so far. Wireframes and fragment swap maps are still needed for:
   - **Posts index:** status badges distinguishing `Published`, `Published + unpublished
     draft`, `Scheduled`, and `Draft`.
   - **Revisions & `409` conflict resolution:** side-by-side metadata + Markdown diff and
     one-click restore / merge-conflict recovery.
   - **Media library:** upload progress, `worker` transcoding state (`Processing…` →
     `Ready` / `Failed`), alt-text defaults, and usage references.
   - **Subfeeds, Team/Invites, Federation moderation & Jobs/DLQ views:** including the
     step-up password modal flow.
