# Game UI Asset Pipeline

## Contents

- Asset decision tree
- Manifest requirements
- Style-anchor workflow
- Prompt construction
- Nine-slice and scalable frames
- Icon families and state variants
- Normalization and integration
- Intellectual-property boundary
- Failure modes

## Asset Decision Tree

Choose the cheapest representation that preserves quality and behavior:

1. **CSS or engine primitives** for simple fills, borders, gradients, masks, meters, and dynamic geometry.
2. **SVG** for tintable icons, crisp scalable marks, simple ornaments, and themeable line work.
3. **Generated raster** for painterly, textured, irregular, or highly art-directed assets.
4. **Nine-slice raster or vector** for scalable framed panels and buttons with protected corners.
5. **Atlas or sprite states** for animation that must preserve exact geometry and timing.
6. **Existing project asset** when it already fits the locked direction and licensing permits reuse.

Do not generate an entire screen as one image when it contains dynamic text, values, focus states, localization, responsive layout, or interaction targets.

## Manifest Requirements

Use `assets/templates/asset-manifest.json`. Every generated or replaced asset should record:

- stable ID and semantic role
- family or style-anchor ID
- output path and source type
- generation size and final logical size
- alpha requirement and transparent padding
- expected silhouette, detail level, and tint behavior
- state variants and geometry-lock requirement
- nine-slice insets where relevant
- maximum file size or compression target
- validation requirements
- generation status and integration status

The manifest is the contract between visual direction, generation, normalization, implementation, and QA.

## Style-Anchor Workflow

1. Generate one compact anchor sheet containing representative surfaces, one primary control, two or three icons, one slot, and one badge.
2. Inspect the anchor at real in-game scale over the actual scene.
3. Reject the direction if silhouettes collapse, ornament competes with text, or materials do not match the game.
4. Use the approved anchor as a visual input for all related generations when the available image tool supports references.
5. Generate related icons or frames as one family or sheet, not independent one-off prompts.
6. Normalize, integrate, and inspect before generating a large library.

Treat the first approved anchor as a production seed, not as loose inspiration.

## Prompt Construction

A production prompt should state:

- asset role and final display size
- game genre, fantasy, and UI metaphor
- material, shape, palette, and icon language from the lock
- view and projection: front-facing, orthographic, isolated
- transparency and padding requirements
- geometry invariants shared by the family
- forbidden content: text, logo, scenery, poster composition, perspective, uncontrolled shadow
- output count, sheet layout, and naming expectation
- whether the result must support tinting, nine-slice, or state overlays

Generate deterministic prompt files with:

```bash
python3 scripts/build_asset_prompts.py \
  --direction /path/to/visual-direction-lock.json \
  --manifest /path/to/asset-manifest.json \
  --out /path/to/asset-prompts
```

### Example constraints

```text
Production-ready game UI asset, not concept art.
Transparent background. No text, letters, numbers, logo, scenery, or poster layout.
Front-facing orthographic presentation with a clear isolated silhouette.
Readable at 32 CSS pixels. Keep 12% transparent padding.
Match the approved family geometry and material language.
```

## Nine-Slice and Scalable Frames

Use nine-slice when corners or edge ornaments must remain fixed while the center expands.

- Protect corners, bolts, notches, and emblem regions.
- Keep the stretch region visually quiet.
- Keep dynamic labels and values outside the generated image.
- Test minimum and maximum component sizes.
- Avoid large baked shadows that clip or scale poorly.
- Record insets in the asset manifest and implementation tokens.

A frame intended for multiple aspect ratios should be generated with a generous neutral center, not with a composition that only works at one width.

## Icon Families and State Variants

Generate an icon family together when possible:

- same perspective and canvas
- same stroke or material weight
- same amount of negative space
- same light direction
- same palette family
- same transparent padding

Prefer one neutral base plus code-controlled tint, edge, and overlay states. Generate separate state art only when the form genuinely changes, such as broken, corrupted, evolved, or fully charged states.

Do not independently generate normal, hover, pressed, and disabled button frames. Keep geometry stable and create those states through overlays, lighting, transforms, color, or a controlled atlas.

## Normalization and Integration

Before integration:

- validate dimensions and alpha
- trim unintended empty area while preserving declared padding
- align icons to a common optical box
- export required densities or integer scales
- compress without introducing halo artifacts
- use stable manifest keys rather than raw filenames as public APIs
- preload critical HUD assets and lazy-load deep menu illustrations
- provide fallback behavior when an optional asset fails

Inspect PNG and SVG files with:

```bash
python3 scripts/inspect_ui_assets.py \
  --manifest /path/to/asset-manifest.json \
  --asset-root /path/to/project
```

Always inspect the integrated result. A clean isolated asset can still fail over a moving, bright, or depth-heavy game scene.

## Intellectual-Property Boundary

Reference products may guide analysis of hierarchy, density, state communication, timing, navigation, and disclosure. Do not:

- reproduce proprietary logos, fonts, icons, illustrations, characters, or textures
- request a near-identical screen, exact branded composition, or trade-dress clone
- bundle screenshots or extracted game assets without permission
- conceal a copied source by superficial recoloring

Translate references into neutral constraints such as “controller-visible persistent focus,” “illustrated reward hierarchy,” or “peripheral high-speed HUD.” Build a new visual language from the target game's own fantasy and assets.

## Failure Modes

- **Style drift:** unrelated prompts were generated without one anchor.
- **Concept-art output:** prompt omitted isolated, orthographic, transparent, and production requirements.
- **Unreadable icons:** generation was judged at 1024px rather than final 24–48px size.
- **Stretched corners:** fixed-size art was used as a flexible panel without nine-slice.
- **State mismatch:** normal and pressed art were generated independently and shift geometry.
- **Localization failure:** labels were baked into images.
- **Scene mismatch:** assets were approved on a blank canvas but not in-engine.
- **Asset bloat:** unique raster art was generated for effects CSS, SVG, or shaders could provide.
