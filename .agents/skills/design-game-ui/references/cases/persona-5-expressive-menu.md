# Persona 5 — Expressive Menu Composition

> Study status: seed observation. Use as a study of graphic direction and transition hierarchy, not as a template to reproduce.

## Why study it

This case is valuable when a game's menu should feel like an extension of character, attitude, or narrative identity rather than a neutral utility panel. It demonstrates how typography, asymmetry, cut shapes, image treatment, and motion can turn navigation into a performance.

## Transferable patterns

- Base composition on a repeatable directional grammar rather than random skew and collage.
- Let active navigation reshape hierarchy while preserving a stable mental map.
- Use high-contrast typography as a structural element, not only as a label.
- Coordinate cut edges, masks, transition direction, cursor motion, and sound.
- Reserve the most expressive transitions for high-level menu changes.
- Keep selected destination and back path obvious even during visual movement.

## Interaction details

- Focus movement should begin with immediate feedback before the larger transition.
- Menu entry and exit should preserve navigation context and prevent accidental repeat input.
- Motion should not hide the next actionable element.
- Reduced-motion mode should preserve hierarchy through static composition, edge, and contrast.
- Long labels and localization need alternate compositions rather than simple text overflow.

## What not to copy

Do not copy exact red-black-white composition, proprietary font treatments, logos, character silhouettes, menu poses, transition choreography, or branded cutout motifs. Randomly rotating text and adding comic-style shapes does not reproduce the underlying system.

## Implementation checklist

- Define a small set of angles, masks, edge weights, and transition directions.
- Create static layouts that remain clear without motion.
- Map high-level navigation to stronger transitions and local navigation to faster feedback.
- Test rapid cancel, re-entry, and repeated directional input.
- Provide a reduced-motion variant.
- Test CJK, Latin, and long translated labels.

## Verification notes

- Source status: `seed-observation`.
- Verify multiple menu levels, not only the opening menu.
- Record transition timing and input lock behavior from a pinned version before source verification.
