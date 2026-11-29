# CasjaysDev — Brand Identity & Artwork Generation Standard

**Version:** 3.0 | 2026-11-29  
**Status:** Authoritative source of truth; supersedes v2 and earlier specifications  
**Purpose:** Give this file to any image-generation AI, designer, or vector artist to create new Casjays Developments artwork without visual drift.

---

## 1. Governing Principle

Sections 24–30 extend the original icon rules to application-specific asset classes and final delivery. Read the entire standard before producing artwork.

For conflicts, explicit user-approved asset-specific instructions take precedence, followed by this standard, then visual references. Application requirements determine the canvas and export format, not the identity. Never silently waive text or vector requirements.

Every new image must look like a new member of the **same Casjays Developments visual family**, not a redesign of the family.

The subject, motif, and accent palette may change. The underlying visual grammar must remain consistent:

- circular / rounded technical badge system
- large central Casjays geometric **C / cube emblem**
- dark navy / black foundation
- cyan / electric-blue brand lighting
- dimensional glossy cyber-tech construction
- organized circuitry, nodes, rings, and platform details
- strong symmetry or near-symmetry
- highly readable curved text
- category-specific motif and color identity
- premium professional finish

The visual language should communicate:

**Open source + cloud + software + infrastructure + security + networking + automation + development + communications.**

---

## 2. Non-Negotiable Rules

1. **One finished image/icon per file. Never make a collage unless explicitly requested.**
2. **All standard icons are circular / rounded badge compositions.**
3. **Every standard icon uses `CasjaysDev` curved along the top inner arc.**
4. **Every standard icon uses its category, tool, service, protocol, or bot name curved along the bottom inner arc.**
5. The top and bottom text must feel integrated into the ring, not pasted over the artwork.
6. **Text legibility is more important than decorative effects.**
7. Every icon must use a **unique accent palette** so icons remain visually distinguishable as a set.
8. Cyan / electric blue remains the common brand base across the entire family.
9. The central Casjays **C / cube emblem** remains the primary brand anchor.
10. The center/surrounding motif must visually communicate the icon subject before the label is read.
11. Preserve the same circular framing, lighting language, dimensional finish, and technical density across the set.
12. No people unless explicitly requested for a special non-icon asset.
13. Do not reduce the identity to flat generic vector clip-art.
14. Do not radically change badge geometry, typography, or layout between icons.
15. Do not duplicate an existing category or tool unless explicitly requested.
16. If SVG is requested, the result must be **true native vector SVG artwork**. Never embed raster artwork.

---

## 3. Core Visual DNA

### Background

- Deep navy to near-black.
- Darkest around the perimeter.
- Enough negative space to keep neon edges clean.
- Avoid gray, white, or bright full-field backgrounds for standard icons.

### Central identity

Use the established **faceted Casjays C / cube emblem**:

- geometric 3D cube/hexagonal construction
- recognizable `C` formed by negative space
- cyan, electric blue, white, and royal-blue facets
- strong beveled or luminous edges
- slight isometric or front-facing perspective
- optional reflections from the icon's accent palette

Do not replace it with:

- a plain letter C
- a generic cube
- a random hexagon
- a flat one-color mark
- another brand's symbol

### Materials and lighting

- glossy dimensional 3D surfaces
- polished metal / glass / composite appearance
- luminous rim light
- reflective highlights
- controlled neon bloom
- darker shadow planes for depth
- small bright node lights

### Technical structure

Use some combination of:

- concentric rings
- segmented arcs
- circuitry
- routing lines
- luminous nodes
- UI panels
- server elements
- cloud/network elements
- platforms/pedestals
- shields / control surfaces / radio waves / data flows when relevant

The composition should feel dense but organized.

---

## 4. Standard Icon Layout — Current Authoritative Convention

This is the default for all category, infrastructure, AI-tool, bot, communications, radio, service, and protocol icons. For application-specific wordmarks, headers, backgrounds and favicons, use Sections 24–25 instead of forcing a circular layout.

### Canvas

- **1:1 square master**
- recommended master size: **1024×1024 or larger**
- circular badge centered inside the square
- maintain safe padding so nothing important is lost in a circular avatar crop

### Top arc

- Exact text: **CasjaysDev**
- Curved along the top inner ring
- Strongly legible
- Geometric / futuristic sans lettering
- White or ice-white face with cyan/blue edge treatment preferred
- May pick up subtle accent-color reflections
- Must never be so curved, stretched, condensed, or glowing that the word becomes hard to read

### Center

- Large central Casjays C/cube
- Category/tool-specific motif integrated around, behind, or above the C
- Motif should be visually obvious and unique
- Maintain symmetrical or balanced radial construction

### Bottom arc

**Implementation requirement:** the lower text path must be constructed so the label reads **left-to-right and upright** along the lower inner arc. Never use a lower-arc path direction that flips the text upside down or forces the reader to rotate the icon. For SVG `<textPath>`, render-test the actual SVG and confirm the baseline orientation visually before delivery.

- Exact requested category/tool/name
- Curved along the bottom inner ring
- Usually uppercase for category icons
- Must remain readable at avatar size
- Long names may use a slightly smaller font, but never become cramped or illegible

### Text rule

**The top and bottom text are mandatory for standard icons unless the user explicitly requests a different asset class.**

Do not add extra taglines, tiny labels, fake UI text, or decorative words.

---

## 5. Text Legibility & Orientation — Hard Requirement

**No icon is acceptable unless every required text element is immediately readable without rotating, tilting, zooming excessively, or mentally reversing the artwork.**

Text readability is a delivery gate, not a stylistic preference.

### Required

- exact spelling and capitalization from the requested label
- top text reads naturally left-to-right across the upper arc
- bottom text reads naturally left-to-right across the lower arc
- all text is upright / right-side-up
- no mirrored, reversed, inverted, upside-down, or backward lettering
- strong contrast against the background
- clean spacing between letters
- sufficient letter height for avatar/icon use
- consistent baseline along the arc
- moderate curvature only
- dark outline/shadow or separation stroke where needed
- glow that enhances the text rather than obscuring it
- long labels may use smaller type, but must still remain clearly readable
- text must remain legible in an actual rendered preview, not only in source code

### Bottom-arc SVG rule

For SVG `<textPath>` labels, **path direction is critical**.

The lower path must be drawn so the rendered text remains upright and reads left-to-right. A lower arc that runs in the wrong direction can make otherwise valid SVG text render upside down.

**Do not assume the text path is correct because the XML is valid. Render it and inspect it visually.**

### Forbidden

- upside-down bottom labels
- reversed or mirrored text
- backward reading order
- excessive warp
- extreme perspective distortion
- letters touching each other
- overlapping glow between letterforms
- decorative effects crossing through text
- circuitry, nodes, flares, or motifs placed on top of letters
- text so small that it only works at full-resolution master size
- relying on viewers to rotate the icon to read the label

If decorative richness conflicts with readability, **reduce the decoration**.

### Mandatory visual QA (all formats)

Before delivery of **every individual asset**, including PNG, WebP, JPEG and SVG:

1. Open the final exported raster file or render the SVG in a real SVG renderer.
2. Inspect the top `CasjaysDev` arc (or applicable wordmark).
3. Inspect the bottom category/tool/name arc (or applicable label).
4. Confirm both are upright and right-side-up.
5. Confirm both read left-to-right.
6. Confirm spelling is exact.
7. Confirm no clipping or overlap.
8. Confirm readability at a reduced avatar-size preview.
9. Fix and rerender any icon that fails.
10. Do not package or deliver the batch until all icons pass.

**XML validity alone is not sufficient validation.** Repeat inspection after any conversion, resizing, quantization, optimization or packaging. Check at actual intended UI size; for general avatars also inspect at 128 and 64 px. If required lettering cannot be readable at an extremely small size, provide a separately identified emblem-only micro-icon, not an unreadable full badge. Never silently omit required text.

---

## 6. Color System

### Shared brand base

Every icon should visually belong to the same family through:

- electric cyan
- bright blue
- royal/deep blue
- ice white
- deep navy / black

### Unique icon accent palette

Each icon should have its own accent identity. Suitable accents include:

- orange / amber / gold
- violet / purple
- magenta / pink
- teal
- emerald / lime green
- red / coral
- yellow

The unique accent palette should appear in:

- ring segments
- small nodes
- circuitry
- motif highlights
- platform lighting
- reflected edges

### Rule

Do **not** make every icon the same cyan/orange or cyan/purple combination.

The family resemblance comes from layout, central C, materials, and cyan/blue base — **not** from using an identical accent palette on every icon.

Aim for professional technical branding, not random rainbow coloration.

---

## 7. Category Motif Rule

The central/surrounding motif must uniquely communicate the subject while preserving the CasjaysDev badge system.

Examples:

- **COMPUTE** → processors, compute nodes, CPU blocks
- **SERVER** → server chassis, rack units
- **DATACENTER** → racks, facility rows, infrastructure towers
- **NETWORK** → routers, switches, globe, routing arcs
- **FIREWALL** → shield, filtered traffic, firewall grid
- **DNS** → globe, name-resolution nodes, DNS records
- **VPN** → secure tunnel, lock, encrypted routing
- **STORAGE** → storage arrays, disk stacks, block/object storage
- **DATABASE** → database cylinders, clustered data nodes
- **KUBERNETES** → orchestration wheel / cluster-control motifs
- **CONTAINERS** → container blocks, cluster stacks
- **MONITORING** → telemetry charts, health graphs, alerts
- **TERRAFORM** → infrastructure blocks / declarative build motifs
- **ANSIBLE** → automation nodes, configuration flow
- **GITOPS** → repository branch + deployment loop
- **PKI** → certificate, key, trust chain
- **SSO** → identity, access nodes, lock/shield
- **API GATEWAY** → endpoints, routed requests, service gateway
- **BROADCASTING** → transmitter, broadcast waves, signal tower
- **ADS-B** → aircraft, tracking signal, position data
- **SDR** → waveform, spectrum, receiver chain
- **HAM RADIO** → transceiver, antenna, RF waves
- **SATELLITE** → satellite, orbit, telemetry
- **RF** → radiating signal arcs
- **ANTENNA** → mast/dipole/array with RF waves
- **SCANNER** → receiver panel, scanning waveform
- **AIRBAND** → aircraft + radio arcs
- **AIS** → vessel, marine tracking nodes
- **APRS** → packet/radio location mesh
- **LORA** → long-range RF arcs and low-power nodes
- **MESHTASTIC** → peer-to-peer mesh nodes
- **WEATHER RADIO** → weather/cloud/radio signal
- **EMERGENCY ALERT** → warning triangle / alert broadcast
- **STREAMING** → media flow / play / distribution nodes
- **PODCAST** → microphone / audio signal
- **AUDIO RELAY** → waveform routed between endpoints
- **VIDEO RELAY** → camera/video stream routed between endpoints
- **TELEMETRY** → charts, sensor data, remote measurement

When creating a new category, use the same logic: **subject-specific motif, same brand system**.

---

## 8. AI CLI / Tool Icon Rules

AI CLI/tool icons use the same standard circular badge convention.

### Required

- `CasjaysDev` curved at top
- tool/CLI name curved at bottom
- central C/cube
- motif relevant to the tool's role
- unique accent palette
- readable text

### Example tool types

- coding assistant → terminal/code panels, paired-agent workflow
- reasoning assistant → model graph / inference nodes
- search/research agent → discovery graph / magnifier / indexed nodes
- autonomous agent → task/workflow execution
- translation/multilingual tool → language nodes / text transformation
- local-model CLI → terminal + local inference/server motifs

Existing examples may include names such as:

- CLAUDE CODE
- CODEX CLI
- GEMINI CLI
- QWEN CODE
- DEEPSEEK
- MISTRAL
- AIDER
- OPENCODE
- CLINE
- ROO CODE
- CONTINUE
- GOOSE
- OPENHANDS
- AMP
- CRUSH

Do not copy another vendor's trademark logo as the dominant mark. The Casjays C remains primary.

---

## 9. Named Bot Rules

Named bots are treated like AI-tool icons.

Examples:

- LYRA
- HERMES
- CLAUDE
- CHATGPT
- GEMINI
- MISTRAL
- QWEN
- DEEPSEEK
- LLAMA
- COPILOT

Use the name on the bottom arc and `CasjaysDev` on the top arc.

Each bot should have a distinct motif and palette.

---

## 10. Primary Business Logo

The primary business logo is a different asset class from standard category icons.

### Current preferred composition

- circular emblem
- **Casjays** curved across the top of the current full business logo; use CasjaysDev only for explicitly requested alternate branding
- large central C/cube
- strong concentric technical rings
- rich but controlled accent colors
- **DEVELOPMENTS** curved along the lower ring for full-business-logo variants
- three centered supporting lines for the current full primary logo (omit only for explicitly requested compact variants):
  - OPEN SOURCE
  - CLOUD
  - SOFTWARE

### Primary palette

- cyan / electric blue base
- white / ice-blue typography
- orange / amber highlights
- purple / magenta depth
- optional teal/green accents

The business logo should be the most complete and polished expression of the identity.

---

## 11. SSO / Authentication Variant

For CasjaysDev SSO / Authentik branding:

### Preferred emblem

- `CasjaysDev` at the top
- central C/cube integrated with a shield / trust boundary
- identity/user nodes
- lock/keyhole motif
- secure routing/circuitry
- `SSO` at the bottom
- richer cyan/blue/orange/purple palette

### Authentik login background

- default aspect ratio: **16:9**
- same Casjays cyber-tech language
- keep a calmer/darker UI-safe region for the login card
- avoid busy text behind the form
- maintain enough contrast for Authentik UI elements

---

## 12. Website / Background Assets

When creating a background instead of an icon:

- default to **16:9**
- preserve Casjays C / rings / circuitry as recognizable brand elements
- extend structure laterally
- use darker negative space where UI will overlay
- do not simply stretch a square icon
- avoid excessive text unless explicitly requested

Typical masters:

- 1920×1080
- 2560×1440
- larger if needed

---

## 13. SVG Requirements — Non-Negotiable

If SVG is requested, deliver **genuine native vector artwork**.

### Allowed native SVG elements

- `<path>`
- `<polygon>`
- `<polyline>`
- `<rect>`
- `<circle>`
- `<ellipse>`
- `<line>`
- `<text>` / `<textPath>` when portability is acceptable
- gradients
- masks
- clip paths
- filters / glows

### Forbidden

- any `<image>` element, including linked or embedded images
- base64 PNG/JPEG/WebP
- external raster URLs
- linked raster files
- an SVG wrapper around a PNG/JPEG

### SVG quality requirements

- valid XML
- proper `viewBox`
- self-contained
- opens in modern browsers
- opens in Inkscape
- renders without missing assets
- no raster content
- render-test **every individual SVG** before delivery
- verify the top and bottom curved text is readable, upright, right-side-up, left-to-right, and correctly spelled
- verify the lower text path does not invert or mirror the label
- verify labels are not clipped at the canvas edge or by masks/clip paths
- inspect a reduced-size render to confirm avatar-scale readability
- prefer outlined vector lettering for final delivery; retain editable text only in a separate source variant or when font availability is confirmed

A raster image renamed or embedded as `.svg` is **not acceptable**.

---

## 14. Typography

### Style

- futuristic geometric sans
- strong technical appearance
- bold enough for small icon sizes
- no ornamental script fonts

### Standard icon text

Top:

**CasjaysDev**

Bottom:

**[ICON NAME]**

Both should follow the circular badge arc.

### Text appearance

- ice-white / white face preferred
- cyan/blue edge or extrusion
- dark separation stroke/shadow
- subtle reflection of the icon-specific accent color allowed

The typography system should remain consistent across an entire set.

---

## 15. Composition Rules

Always favor:

- centered hierarchy
- circular / radial structure
- symmetry
- clean silhouette
- central C dominance
- clearly separated top text / motif / bottom text
- technical nodes and paths that visually connect components
- layered depth

Typical visual depth stack:

1. dark field
2. outer ring
3. inner ring / circuitry
4. subject motif
5. central C/cube
6. platform / nodes / foreground accents
7. integrated curved text

Avoid:

- random framing systems
- unrelated badge shapes
- off-center clutter
- flat stock icons
- cartoonish styling
- overcomplicated micro-details
- unreadable text
- unrelated logos dominating the central C

---

## 16. Output Discipline

- one standalone image per file
- no collages unless explicitly requested
- generate every item as an individual file
- keep filenames descriptive and stable
- use lowercase kebab-case or snake_case consistently within a directory
- do not overwrite approved icons unless explicitly requested
- validate every SVG before delivery
- **render-check every individual asset in the batch, not merely representative samples, regardless of format**
- reject/fix any icon with upside-down, mirrored, reversed, clipped, misspelled, or unreadable text
- package the batch only after all icons pass visual QA

---

## 17. Directory / Asset Organization

Suggested asset grouping:

- `primary/`
- `infra/`
- `ai-tools/`
- `bots/`
- `broadcast-radio/`
- `sso/`
- `backgrounds/`
- `web/`
- `community/`
- `support/`
- `monitoring/`
- `wordmarks/`
- `headers/`
- `favicons/`

For the broadcasting / ADS-B / SDR / ham / RF / telemetry family, the preferred directory name is:

**`broadcast-radio/`**

---

## 18. Reference Priority

When actual approved images are available, use them as visual references in this order:

1. current primary Casjays circular logo
2. current clean central C/cube artwork
3. current rounded `CasjaysDev` top-arc category examples
4. current category-specific approved examples
5. current AI-tool / bot examples
6. current SSO examples
7. current background/banner examples

The **written rules in this specification are authoritative**. Reference images are examples of the system, not permission to copy every detail literally.

---

## 19. Universal AI Prompt Template — Standard Icon

Use this as a reusable prompt with any image-generation AI:

> Create a **1:1 circular CasjaysDev [CATEGORY/TOOL] icon** using the established Casjays visual identity. Use a dark navy-to-black background, concentric segmented cyber-tech rings, a large central faceted cyan/blue Casjays C/cube emblem, glossy dimensional metal/glass surfaces, luminous circuitry, routing nodes, and a futuristic circular platform. Curve the exact text **CasjaysDev** cleanly along the top inner arc. Curve the exact text **[ICON NAME]** cleanly along the bottom inner arc. Both text lines must remain highly readable at avatar size, with strong contrast, clean spacing, and no decorative elements crossing the letters. Use cyan/electric blue as the common brand base, but give this icon a unique professional accent palette using **[ACCENT COLORS]**. Integrate a subject-specific motif for **[SUBJECT]** around the central C so the category is visually obvious before reading the label. Keep the composition strongly symmetrical, detailed but organized, premium, professional, and consistent with the CasjaysDev icon family. No collage, no flat generic icon, no unrelated branding, no extra text, no photoreal people.

---

## 20. Universal AI Prompt Template — True SVG

> Create the icon as a **real native SVG**, not a raster image inside an SVG wrapper. Use only vector paths, polygons, rectangles, circles, lines, gradients, masks, clips, filters, and text/textPath or outlined vector lettering. Do not use `<image>` elements, base64 raster data, linked PNG/JPEG/WebP files, or external raster assets. Include a proper square `viewBox`, keep the artwork self-contained, and ensure it opens correctly in a browser and Inkscape. Render-test **every individual SVG** before delivery. Confirm the top and bottom curved text are upright, right-side-up, left-to-right, correctly spelled, unclipped, and clearly readable at icon/avatar size. If a lower `<textPath>` renders upside down or backward, reverse/correct the path geometry and rerender before delivery.

---

## 21. Negative Prompt / Failure Prevention

When supported, append:

> Avoid flat clip-art, generic stock-logo styling, a plain letter C, a generic cube, identical accent colors across every icon, excessive rainbow coloration, childish gaming aesthetics, photoreal humans, random asymmetry, clutter, tiny unreadable labels, heavily warped lettering, text hidden by glow, decorative elements crossing letters, extra words, misspelled labels, unrelated brand logos, low contrast, washed-out lighting, radically different badge geometry, collage layouts, watermarks, and raster content embedded in SVG.

---

## 22. Pre-Delivery Checklist

Before accepting any icon, confirm:

- [ ] Is the icon circular / rounded and clearly part of the CasjaysDev family?
- [ ] Does `CasjaysDev` appear curved at the top?
- [ ] Does the exact icon/tool/category name appear curved at the bottom?
- [ ] Are both text lines clearly readable at avatar size?
- [ ] Is `CasjaysDev` upright, right-side-up, correctly spelled, and reading left-to-right?
- [ ] Is the bottom label upright, right-side-up, correctly spelled, and reading left-to-right without rotating the icon?
- [ ] Is any text mirrored, reversed, inverted, or backward? If yes, reject the icon.
- [ ] Is the text free of overlaps, clipping, excessive warp, and glow interference?
- [ ] Was this **specific SVG** rendered and visually inspected after generation?
- [ ] Is the central C/cube immediately recognizable?
- [ ] Is cyan/electric blue still the shared brand base?
- [ ] Does this icon have its own distinct accent palette?
- [ ] Does the motif clearly communicate the requested subject?
- [ ] Is the composition symmetrical / organized?
- [ ] Is the result premium and professional rather than cartoonish?
- [ ] Is there only one finished icon in the file?
- [ ] If SVG, is it valid true-vector artwork with zero raster content?
- [ ] Has the SVG been render-tested?
- [ ] Does the filename and directory grouping make sense?

---

## 23. Final Rule (applies to all asset classes)

**An icon with unreadable, upside-down, mirrored, reversed, clipped, or misspelled text is a failed asset and must not be delivered.**

**The CasjaysDev brand system is defined by consistency of structure and identity, with uniqueness expressed through subject motif and accent color.**

For standard icons, keep the circular badge convention, central C/cube, technical framing, dimensional neon finish, and readable curved text. For other asset classes, use the corresponding layout below. Change the motif and palette to fit the subject — not the underlying identity.


---

## 24. Application compatibility — mandatory before generation

1. Identify the exact application, version/commit when known, settings field and rendering location (sidebar, login, status page, favicon, banner, etc.). Do not confuse marketplace/extension artwork with instance branding.
2. Consult official documentation and, if needed, the actual frontend component, stylesheet, upload handler and backend validator. Trace accepted MIME types/extensions, pixel limits, aspect ratio, maximum bytes, transparency, object-fit, crop behavior, display size, and light/dark treatment. A README alone is not sufficient if it lacks the relevant constraints.
3. Record the source URL, version/date, confirmed constraints and any unresolved constraints. Distinguish an actual enforced limit from a recommended master size. Never claim to have inspected code that was inaccessible.
4. If requirements remain unknown, explicitly label the proposed dimensions as a design assumption; choose a reversible export with safe padding or request the exact field screenshot only if necessary. Do not invent a required ratio.
5. Select the correct asset class before generating. Preserve proportions; never stretch a square badge into a wordmark.
6. Verify the exact delivered file (decoded dimensions, actual byte count, format, alpha if needed). For a strict 200 KB cap use fewer than 200,000 bytes, or a lower ceiling if the application validates encoded payload size. Optimize losslessly first, then resize/quantize as necessary. Reinspect text and transparent edges after optimization. Never claim upload success without actual testing.

### Known project examples (not universal upstream specifications)

| Application / context | Brand content | Asset class / design decision |
|---|---|---|
| Authentik, casjay.pw | CasjaysDev / SSO | Badge or dedicated brand logo; separate 16:9 login background with quiet form region |
| Mastodon, casjay.social | CasjaysDev / casjay.social | Circular community badge and wide server banner; approved purple/cyan social motif |
| Zulip, casjay.net | CasjaysDev Community | Circular community mark; user-requested organization logo 200×25 (8:1), separate compact layout |
| ServerKit | CasjaysDev / SERVER OPS | Wide wordmark; user-reported strict under-200 KB upload limit; 1000×333 PNG export delivered at 47,453 bytes. Exact required ratio not established. Do not confuse with extension artwork. |
| Zammad, casjay.support | CasjaysDev / SUPPORT | Circular support emblem and wide support header; headset, ticket and chat motifs |
| Uptime Kuma | DOMAINS, SERVERS, SERVICES, DATABASES | Four separate category badges, generic functional labels; no mandatory third-party wordmark |
| News | CasjaysDev / NEWS | Circular news badge, globe/newspaper/RSS/broadcast motifs |

These examples document prior design choices and reported constraints, not verified current application requirements. Recheck the relevant version for each new request.

## 25. Asset-class layout matrix

| Class | Layout | Text | Default master (when no application constraint) |
|---|---|---|---|
| Standard, infra, AI, bot, radio, monitoring | Circular segmented badge, central C, subject motif | Top CasjaysDev; bottom exact category, upright curved | 1024×1024 or larger |
| Full primary | Circular badge with four angular framing arms and central faceted C | Casjays top; DEVELOPMENTS bottom; OPEN SOURCE / CLOUD / SOFTWARE stacked inside | 1024×1024 or larger |
| Horizontal wordmark | C emblem left, wordmark right; optional compact motif | CasjaysDev and service label, straight baseline | 4:1 suggested starting point; application overrides |
| Wide header/banner | Emblem or badge on left, prominent wordmark/service and optional domain on right; technical framing | Large, straight, readable text; avoid repetition unless approved | 3:1 suggested starting point; application overrides |
| Website/login background | Extended cyber-tech scene; off-center emblem, quiet UI-safe region | No text unless requested | 1920×1080 (16:9) |
| Favicon / micro-icon | Simplified faceted C and optional ring; recognizable silhouette | No text by design; separate from standard badge | Vector master; test 16, 32, 48 px |

For compact wordmarks, remove decorative hardware before reducing lettering. Do not cram a full circular badge with tiny text into a 25 px high slot. Preserve the shared cyan/blue identity and the service accent. Use transparent exterior padding for UI logos when appropriate, while retaining dark internal separation for white lettering. Test on both light and dark surfaces if both are supported. Full backgrounds remain opaque unless explicitly requested otherwise.

### Generic service naming

For white-label installations use the functional name (SERVER OPS, SUPPORT, COMMUNITY, NEWS, SSO, etc.) instead of the upstream product name when the user wants a generic brand. Explicitly requested AI CLI names, bot names, domains and protocols remain exact. Do not add vendor logos or product names automatically. Use only requested text; motifs can represent a function without extra words. Approved historical examples containing extra words do not override this rule.

## 26. Canonical emblem and typography implementation

Use the current primary and approved circular DEV/CLOUD/SECURITY examples as the shape authority. Keep the right-opening angular C, hexagonal/isometric silhouette, cyan/white top planes, blue shadow planes and consistent bevels. The optional internal cube is a reference-supported variant; select one for a batch and keep it consistent. Do not substitute arbitrary monograms or rotate the emblem. When a canonical vector master exists, reuse its paths rather than redrawing it. No exact canonical SVG geometry has been formally approved yet; do not claim that a newly traced master is identical or approved.

For a 1024×1024 SVG, the following illustrative baseline geometry is left-to-right on both arcs (adjust radius/position to suit measured lettering):

```svg
<defs>
  <path id="topArc" d="M 112 512 A 400 400 0 0 1 912 512"/>
  <path id="bottomArc" d="M 92 512 A 420 420 0 0 0 932 512"/>
</defs>
<text text-anchor="middle"><textPath href="#topArc" startOffset="50%">CasjaysDev</textPath></text>
<text text-anchor="middle"><textPath href="#bottomArc" startOffset="50%">SUPPORT</textPath></text>
```

Both paths begin on the left. Upper sweep is 1; lower sweep is 0 in the normal SVG coordinate system. Never apply a mirror transform or reverse character order as a workaround. Measure glyph advances, center by actual width, avoid overly steep endpoints, and leave a dedicated dark text band between rings. For long labels, use a wider safe arc or less condensed type before reducing letter height. Convert final text to paths if possible; compare before/after renders and keep accessible title/description containing the exact name. This example is geometry guidance, not a complete finished icon or a substitute for actual rendering.

## 27. Palette registry and inventory

Use the shared base consistently. Suggested implementation tokens (not measured official brand colors): navy #03091C, cyan #00E5FF, blue #1264FF, deep blue #1233B8, ice white #F2FCFF. Record actual colors used in new SVGs or design intent for generated raster artwork; do not imply pixel-exact palette values for legacy PNGs.

Register asset ID, category, dominant/secondary accents, where accents appear, file path, format, dimensions, bytes, reference/version, approval and QA status. Check neighboring icons at thumbnail size; different hex codes alone are insufficient if they look identical. Related logo/header variants may share the same service palette deliberately. The primary can combine richer balanced accents. Suggested seed assignments from approved visual examples: DEV lime/yellow-green; CLOUD violet/magenta; SECURITY orange/red; SUPPORT orange/teal/purple; SOCIAL violet/magenta; DATABASES gold/teal; SERVICES lime/magenta. DOMAINS and SERVERS have similar warm accents in existing examples: differentiate future revisions only when requested, e.g. DOMAINS violet/amber versus SERVERS steel blue/copper. Do not recolor approved artwork silently.

Keep a portable inventory alongside the spec. Prior generation is not proof of approval or QA. Mark historical, superseded, generated, approved, and validation-pending states separately. Check duplicates by semantic category as well as file hash; alternate formats/layouts of the same service are legitimate variants. Do not reuse old primary or rejected artwork as current design authority. The supplied inventory records available files and archive members, not a certification that historical SVGs passed visual QA. The earlier broadcast-radio archive has a known lower-arc defect; a corrected archive was previously reported but is not present in the current workspace. Treat the original archive as requiring repair/revalidation, not a master.

## 28. Portable reference bundle

Use relative paths rather than chat IDs or machine-specific /mnt/data paths. Include the current primary, approved color-distinct circular DEV/CLOUD/SECURITY examples, and useful approved social/wordmark/header references. Label other application examples as generated references unless explicit approval is documented. Attach the images themselves when the receiving AI accepts images. A text-only AI can use this specification, but exact visual fidelity cannot be guaranteed without reference assets or canonical vector geometry. Do not pretend to have inspected a missing reference. Use the manifest to identify the correct file.

## 29. Mandatory workflow and final QA report

For each request: read this standard; inspect the closest references; classify asset; verify application requirements; check inventory; assign palette and motif; generate individual assets (normally batches of five for large sets); render and visually inspect every final file; repair and repeat; verify format/dimensions/bytes; package only validated assets. Review each image at full size and actual display size. For SVG test a real renderer, ensure valid XML, correct viewBox, no image elements, no raster payloads, no external dependencies, and no active scripts or remote resources. Keep a per-file checklist with text orientation/spelling, clipping, contrast, emblem, motif, palette, renderer/size, format, dimensions, bytes and pass/fail. For raster files inspect the decoded final export, not just the generator preview. Include all files individually, with optional ZIP and manifest. Verify ZIP members and integrity before delivery. Do not report tests that were not performed; if a renderer or application is unavailable, label the limitation explicitly. A valid file that looks wrong fails.

## 30. Universal request template (all asset classes)

```text
Use CasjaysDev Brand Identity & Artwork Generation Standard v3.
Asset class: [badge / primary / wordmark / header / background / favicon]
Subject/function: [subject]
Exact required text: [top / bottom / wordmark / domain, as applicable]
Application/version/settings field: [if relevant]
Verified constraints and sources: [dimensions, ratio, formats, bytes, UI size]
Output: [SVG / PNG / other, count, directory]
Reference files: [relative paths from bundle]
Accent palette: [unique assignment or select from registry]
Preserve the central C geometry, typography, material language and shared base.
For circular icons use the approved upright curved top/bottom text convention.
For rectangular assets use the dedicated layout, never stretch a badge.
Produce standalone files. Render and inspect every final file at intended size.
Verify exact spelling, orientation, format, dimensions and file size after export.
Deliver only passing assets; disclose any unverified application constraints.
```

**Final acceptance principle:** consistency is mandatory; creativity belongs in the motif and accent palette, not in a new brand identity. Text must remain upright and readable wherever text is required.