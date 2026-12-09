# Hades — Reward Selection and Illustrated Hierarchy

> Study status: seed observation. Verify against a pinned platform and version before citing implementation details as factual.

## Why study it

This case is useful when an action game needs reward choices, dialog, or upgrade surfaces that feel illustrated and thematic without becoming slow to navigate. It demonstrates how strong character, icon, frame, and color identity can coexist with rapid controller selection.

## Transferable patterns

- Give each reward category a stable semantic identity through icon silhouette, accent family, and framing.
- Keep the decision count small and visually distinct during active reward selection.
- Let illustration and ornament support hierarchy rather than surround every label with equal detail.
- Separate the choice object from explanatory detail so players can scan choices before reading.
- Use one dominant focal element and subordinate metadata, costs, and action hints.
- Preserve the game fantasy through art direction while retaining conventional confirm and cancel behavior.

## Interaction details

- Focused choice should become immediately dominant through edge, scale, art emphasis, or label treatment.
- Confirm should trigger a stronger reward response than simple navigation.
- Back or cancel should remain predictable and should not accidentally commit a choice.
- Controller focus should remain visible when character art, particles, or high-contrast backgrounds animate.
- Long descriptions should not change the geometry of neighboring choices.

## What not to copy

Do not copy exact Greek motifs, proprietary portraits, icons, typography, voice, palette, screen composition, or animation timing. Avoid applying illustrated frames to every routine setting or inventory row merely because this case is visually rich.

## Implementation checklist

- Define reward categories and their neutral semantic tokens.
- Create one approved frame and icon style anchor.
- Test three states: browsing, focused choice, confirmed reward.
- Keep confirm feedback stronger than focus feedback.
- Test controller repeat, rapid direction changes, and long localized descriptions.
- Capture the screen over the real reward background, not only on a blank mockup.

## Verification notes

- Source status: `seed-observation`.
- Pin exact game version, platform, and source URLs before upgrading to `source-verified`.
- Observe at least reward browse, focused, confirm, and dialog states.
