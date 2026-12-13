---
name: svg-diagram-authoring
description: Use when creating, editing, or reviewing standalone SVG diagrams and wireframes (especially under docs/assets/diagrams/). Covers FogBlog blueprint styling, portable glyphs, planar node/exit ordering, corridor edge routing, collision checks, and visual verification.
---

# SVG Diagram Authoring

Follow these rules whenever creating or editing standalone SVG diagrams (architecture topologies, data-flow plates, dependency graphs, and UI wireframes).

## 1. Self-Contained Blueprint Styling & Portability

SVGs embedded via `<img src="…">` or viewed outside a browser stylesheet have no access to `docs.css` CSS variables.

- **No `var(--...)` custom properties:** inline all colors directly so `<img>`, GitHub previews, and headless rasterizers render identical contrast.
- **No external dependencies:** never use scripts, `<foreignObject>`, external `<link>`/`@import`, or external `href` references.
- **FogBlog blueprint palette:**
  - Plate fill: `#0e2a4a` with a subtle `25px`–`28px` `#grid` pattern (`rgba(234,243,253,.06)`) and outer `.frame` (`rgba(169,200,234,.35)`).
  - Primary text: `#eaf3fd`; secondary text, arrows, and sublabels: `#a9c8ea`.
  - Box roles: default (`rgba(234,243,253,.06)`, stroke `rgba(169,200,234,.55)`), accent/next (`rgba(125,211,252,.10)`, stroke `#7dd3fc`), store/transaction (`rgba(110,231,183,.08)`, stroke `#6ee7b7`), draft (`rgba(196,181,253,.12)`, stroke `#c4b5fd`), optional/planned/external (dashed stroke `5 3` or `4 3`).
  - ViewBox sizing: keep width `≤ 1000` (typically `960`–`980`) and `font-size` `11`–`14` px so labels stay legible inline.
- **Portable glyphs only:** use standard ASCII/Latin text (`v`, `>`, `*`, `o`, `+`, `x`, `·`, `—`, `…`) for UI wireframe icons and status markers. Avoid specialized Unicode pictographs (`⌘`, `✎`, `⧖`, `↻`, `▾`, etc.) that render as missing-glyph boxes in Linux/headless SVG rasterizers.
- **Strict XML escaping:** escape `&` as `&amp;` in `<text>`, attributes, and XML comments.

## 2. Layout, Ordering & Edge Routing

Design the graph topology for readability before tweaking Bezier control points:

1. **Order nodes to minimize long crossings:**
   - Group nodes into clear columns/waves or left-to-right flow stages.
   - Arrange nodes vertically within each column so high-degree external targets or edge-skipping nodes sit adjacent to the top/bottom corridors they need (e.g., placing an actor or store at top-left/top-right so direct upload lines run cleanly across the top margin instead of cutting through unrelated middle boxes).
2. **Monotonic exit and entry ordering (zero near-box tangles):**
   - When multiple arrows leave the same side of a box, order their exit coordinates strictly top-to-bottom (or left-to-right) matching the vertical order of their downstream corridors or target boxes.
   - Never cross two edges immediately outside the same box border.
3. **Route skip edges through explicit corridors (`C … L … C …`):**
   - Give multi-column skip edges dedicated horizontal lanes between or outside intermediate boxes (`M x0,y0 C … x1,yLane L x2,yLane C … x3,y3`), rather than sweeping wide `C` curves across box corners.
   - Maintain **≥ 18–24 px clearance** from every non-endpoint box and corner radius; never let an edge touch or pass through any box interior.
4. **Legible edge labels:**
   - Back every label that sits near or on a path with a matching plate-colored `<rect class="pill" fill="#0e2a4a" opacity=".92" rx="3" .../>` placed immediately before the `<text class="elbl">`.
   - Position pills on clean segments away from box borders and *never* on top of an unrelated crossing line.

## 3. Parity With Sibling Docs

- When a diagram mirrors a Mermaid graph in a sibling `.md` file, verify node labels, statuses, and the exact edge set match 1-to-1.

## 4. Mandatory Verification Before Finishing

Never finish an SVG change without running both checks:

1. **Geometry collision & clearance audit:** sample all `<path>` commands (`M`, `L`, `C`) at fine intervals and check against every box `<rect>` (excluding endpoints on source/target boxes) to verify **zero interior collisions** and clean clearance (`≥ 18 px` from non-endpoint boxes), plus minimal edge crossings.
2. **Visual inspection:** inspect the rasterized SVG directly via `read <path>:img` (confirming contrast, pill placement, arrowhead orientation, no clipped text, and no tofu/missing-glyph boxes).
