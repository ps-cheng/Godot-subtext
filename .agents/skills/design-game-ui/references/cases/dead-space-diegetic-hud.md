# Dead Space — Diegetic HUD and Spatial Interaction

> Study status: seed observation. Analyze the relationship between fiction, camera, and readability rather than copying specific holographic art.

## Why study it

This case is useful when a game wants low-chrome tension or interface elements that appear to belong to the world. It shows the benefits and costs of moving health, inventory, and information into character- or world-attached surfaces.

## Transferable patterns

- Attach critical information to a stable in-world anchor only when players can read it during actual control.
- Preserve spatial continuity when opening a menu, but explicitly change input ownership.
- Use depth, projection, and animation to support fiction without sacrificing hierarchy.
- Keep a screen-space or accessibility fallback available when world conditions make the display unreliable.
- Limit persistent diegetic information to what meaningfully benefits from spatial placement.

## Interaction details

- Opening a spatial menu must gate camera, weapon, and interaction input deliberately.
- Camera framing and distance should move the UI into a readable range without disorienting the player.
- Focus, selection, and back behavior must remain explicit even when the interface looks holographic.
- Occlusion, lighting, bloom, motion blur, and character animation can all reduce legibility.
- Interrupted transitions and combat resumption require deterministic state restoration.

## What not to copy

Do not copy proprietary hologram styling, suit indicators, layouts, sound design, iconography, fonts, or narrative devices. Do not force settings, accessibility controls, or long text into world space when a conventional screen-space surface is clearer.

## Implementation checklist

- Define why each element is diegetic rather than screen-space.
- Specify world anchor, camera range, occlusion, and fallback behavior.
- Create an input-ownership matrix for gameplay, menu opening, menu active, and close.
- Test dark, bright, moving, and combat backgrounds.
- Test reduced motion, subtitle coexistence, and large text.
- Capture both gameplay and menu transition states.

## Verification notes

- Source status: `seed-observation`.
- Pin remake or original version explicitly when sources are added.
- Observe health, inventory open, focus movement, close, and combat-resume states.
