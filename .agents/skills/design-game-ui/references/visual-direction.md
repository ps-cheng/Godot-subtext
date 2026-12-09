# Visual Direction and Perceived Quality

## Contents

- Quality model
- Visual-direction lock
- Token hierarchy
- Typography and iconography
- Material and depth
- Effect budget
- Placeholder audit
- Review questions

## Quality Model

Treat perceived quality as the product of five systems:

1. **Coherence** — components look as if they belong to the same game and world.
2. **Hierarchy** — players can identify the next decision and critical state immediately.
3. **Optical precision** — spacing, alignment, icon scale, baseline, edge weight, and contrast feel deliberate.
4. **Material credibility** — surfaces respond consistently to light, depth, wear, glow, and interaction.
5. **Behavioral consistency** — similar controls react similarly while different semantics remain distinguishable.

More decoration does not automatically increase quality. A restrained interface with stable spacing, strong typography, consistent icon silhouettes, and complete feedback states usually reads as more finished than a noisy interface with unrelated effects.

## Visual-Direction Lock

Before creating assets or styling multiple components, define:

- **Game fantasy:** what role the player inhabits and what emotional state the UI should support.
- **UI metaphor:** instrument panel, spellbook, field terminal, broadcast overlay, toy box, tactical map, cockpit, archive, or another coherent source.
- **Material language:** glass, paper, metal, enamel, hologram, fabric, stone, ink, plastic, projected light, or intentionally abstract graphics.
- **Shape language:** corner treatment, cuts, arcs, asymmetry, framing, border rhythm, silhouette complexity.
- **Typography:** display, body, numeric, condensed or expanded use, casing, tracking, and fallback behavior.
- **Palette:** neutral surfaces, primary accent, selection, success, warning, danger, disabled, rarity, and team colors.
- **Icon language:** filled or outlined, stroke weight, perspective, detail level, optical box, and tintability.
- **Motion tone:** mechanical, elastic, soft, snappy, ceremonial, digital, heavy, or nearly static.
- **Effects budget:** where blur, glow, noise, particles, shake, chromatic effects, and bloom may appear.

Use `assets/templates/visual-direction-lock.json` as a working schema.

## Token Hierarchy

Use three token layers:

### Primitive tokens

Raw values such as spacing, radii, duration, easing, opacity, and color ramps.

```css
--space-2: 0.5rem;
--motion-fast: 110ms;
--surface-800: #16191f;
```

### Semantic tokens

Meaningful roles independent of a component.

```css
--ui-text-primary: var(--neutral-050);
--ui-edge-focus: var(--accent-300);
--ui-state-danger: var(--danger-400);
```

### Component tokens

Overrides for a specific component family.

```css
--button-depth: 3px;
--slot-selected-edge: var(--ui-edge-selection);
```

Avoid introducing a new raw value when an existing semantic token already expresses the role. Do not hard-code rarity, danger, or focus colors independently in each component.

## Typography and Iconography

- Use a display face only where its personality survives the target size.
- Use a highly readable body face for long copy, settings, tooltips, and localization.
- Use tabular or monospaced numerals when values update frequently or must align.
- Define minimum text sizes by platform and viewing distance, not by aesthetic preference alone.
- Test long English strings, CJK text, accented characters, numbers, and mixed-script labels.
- Align icons optically, not only by equal bounding boxes.
- Keep one icon family per semantic layer unless a deliberate contrast exists.
- Prefer silhouette and internal negative space that remain legible at final size.
- Do not use emoji as production icons unless the product deliberately uses platform-dependent emoji styling.

## Material and Depth

Define a small depth scale:

- `0`: embedded or background information
- `1`: standard surface
- `2`: hover or raised selectable surface
- `3`: focused, dragged, or primary action
- `4`: blocking modal or critical event

Make depth changes coherent:

- raised surfaces gain separation, not necessarily larger blur
- pressed surfaces reduce depth and move toward the background
- selected surfaces remain stable and use persistent markers
- disabled surfaces lose action cues without becoming illegible

If generated frames are used, keep text and dynamic content in DOM or engine text layers. Use nine-slice or layered composition so corners and edge details do not stretch.

## Effect Budget

Reserve effects by semantic importance:

| Effect | Default use |
|---|---|
| Soft edge highlight | hover and focus |
| Persistent accent edge | selected or equipped |
| Glow | focus, rare reward, critical state |
| Blur | blocking overlay or depth separation |
| Shake | invalid action, impact, danger |
| Particles | reward, unlock, milestone |
| Long reveal | major menu entry or reward ceremony |

Do not combine glow, scale, shake, particles, color cycling, and sound on routine controls. A strong effect loses meaning when every control uses it.

## Placeholder Audit

Flag the following as polish debt unless intentional:

- emoji or arbitrary Unicode used as production icons
- mixed icon libraries with inconsistent stroke and optical size
- default browser select, checkbox, scrollbar, or focus treatment
- flat gray rectangles used as final framed surfaces
- generic full-width header and footer around an active 3D scene
- default system typography with no sizing or hierarchy rationale
- unregistered hard-coded colors and shadow recipes
- unexplained gradients or glow added independently per component
- hover-only interaction with no focus, touch, or gamepad equivalent
- stock illustration or generated art that conflicts with the locked direction

## Review Questions

Before approving the direction, ask:

- Can the player identify the critical information in one glance?
- Does the UI express the game fantasy without obscuring the scene?
- Are typography, icon detail, and ornament appropriate at final scale?
- Is there one clear depth and edge language?
- Are selection, focus, hover, danger, rarity, and disabled states semantically distinct?
- Does the direction remain coherent after removing glow and motion?
- Can the design survive mobile, localization, controller focus, and reduced motion?
