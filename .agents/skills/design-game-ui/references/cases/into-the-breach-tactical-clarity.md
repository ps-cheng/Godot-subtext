# Into the Breach — Tactical Preview and Consequence Clarity

> Study status: seed observation. Focus on previewing consequences and reducing ambiguity in a dense tactical state.

## Why study it

This case is useful for turn-based tactics, puzzle strategy, and any interface where players must understand the exact result of an action before committing. It demonstrates how selection context, target validity, attack direction, damage, displacement, and environment can be layered without hiding the board.

## Transferable patterns

- Preview the consequence of the current action, not only its target.
- Distinguish current state, preview state, invalid state, and committed result.
- Keep unit details contextual to the current selection.
- Use board overlays with restrained opacity and clear edge language.
- Make cancel or hover-out restore the original state without residue.
- Prioritize deterministic information over decorative animation.

## Interaction details

- Selection should expose legal actions before commitment.
- Hover or focus preview should update immediately and revert cleanly.
- Invalid targets need a reason, not only a red tint.
- Confirm should be visually and audibly distinct from preview.
- Keyboard, pointer, controller, and touch need equivalent inspect and commit paths.
- Preview overlays must not obscure unit identity or terrain rules.

## What not to copy

Do not copy exact pixel art, tile icons, palette, panel layout, symbols, or combat terminology. Do not assume deterministic preview is appropriate for games built around hidden information or uncertain outcomes; communicate probabilities instead.

## Implementation checklist

- Enumerate current, preview, invalid, committed, and enemy-intent layers.
- Define a stable overlay priority and color-plus-shape language.
- Test preview cancellation, rapid target changes, and undo if supported.
- Show reasons for invalid actions.
- Test dense boards and multiple simultaneous consequences.
- Capture before-selection, preview, invalid, and committed states.

## Verification notes

- Source status: `seed-observation`.
- Verify on at least one complex board rather than an early tutorial only.
- Record which consequences are deterministic and which are inferred.
