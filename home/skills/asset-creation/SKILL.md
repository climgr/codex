---
name: asset-creation
description: Create Casjays Developments brand-family artwork, including icons, wordmarks, headers, backgrounds, favicons, and native SVGs, while following the current visual standard and application constraints.
---

# Casjays Developments Asset Creation

Use this skill when creating or revising Casjays Developments visual assets. The complete Brand Identity & Artwork Generation Standard v3 is in [references/casjays-image-spec.md](references/casjays-image-spec.md); read and follow it for every asset. Its visual rules and delivery gates are authoritative.

## Workflow

1. Identify the requested asset class, subject/function, exact text, output format, destination/application and version, relevant settings field, and whether this is a new asset or revision. Use context when it supplies these details; ask only for information that materially affects the result.
2. For application-specific assets, check authoritative documentation and, when needed, the actual frontend, upload handler, and backend validator. Record sources, versions, enforced limits, display behavior, and unresolved constraints. Treat unknown dimensions as assumptions; never invent application requirements or claim an inspection that did not happen.
3. Check available approved references and the asset inventory before creating anything. Preserve approved assets unless revision is requested, avoid semantic duplicates, and assign an accent palette that remains distinct beside neighboring assets. Reuse canonical emblem vectors when available; do not claim a new trace is canonical or approved.
4. Select the matching layout from the standard: badge, full primary, horizontal wordmark, wide header, background, or favicon/micro-icon. Application requirements determine canvas and export format, not brand identity. Never stretch a badge into a rectangular layout or cram full badge text into a compact slot.
5. Produce one standalone file per asset with a stable descriptive filename. Use genuine native vectors for requested SVG; never wrap or link raster art as SVG. Keep backgrounds opaque unless transparency is requested or appropriate to the documented UI.
6. Treat exact text as a hard delivery requirement wherever the asset class requires it. Inspect the final exported file at full size and actual display size; for avatars also inspect at 128 px and 64 px. Correct spelling, orientation, legibility, clipping, contrast, and overlap before delivery. Do not silently omit required lettering; a separate emblem-only micro-icon is allowed only as an additional identified asset when the standard permits it.
7. Render and visually inspect every individual final file, raster and SVG, after conversion, optimization, resizing, or packaging. For SVG, validate XML and viewBox, render in a real renderer, and confirm no image elements, raster payloads, external dependencies, scripts, or remote resources. Prefer outlined final lettering and compare its render against the source.
8. Verify the exact deliverable's decoded dimensions, format, byte count, and alpha where relevant. Optimize losslessly first, then resize or quantize as needed, and reinspect the resulting file. Verify any ZIP's members and integrity.
9. Deliver only passing assets. Include file paths and a per-file QA report covering text, visual checks, renderer/display size, format, dimensions, bytes, and pass/fail. Clearly disclose unverified application constraints or unavailable renderers; never report checks or upload success that did not occur.

Image-generation systems may render requested lettering inaccurately. Inspect the final exported image and use a controllable vector or compositing workflow to correct lettering; do not deliver guessed, misspelled, mirrored, or unreadable text. If the selected tool cannot satisfy the specification after iteration, explain the limitation and provide a workable alternative rather than presenting a failed asset as complete.

When the user requests a different asset class or explicitly overrides a standard convention, follow that request for the relevant asset while retaining other applicable brand rules. Do not add extra text, collateral assets, or external publication steps that were not requested.
