# Destiny 2 — Controller-first Inventory Navigation

> Study status: seed observation. This study focuses on grid navigation, cursor behavior, and progressive disclosure.

## Why study it

This case is useful for loot-heavy games that need dense inventory information across controller and pointer input. It demonstrates how a grid, movable cursor, rarity hierarchy, item detail, comparison, and loadout context can coexist.

## Transferable patterns

- Keep item tiles visually scannable while placing detailed statistics in a consistent secondary region.
- Use persistent equipped, selected, locked, and new markers that do not depend only on color.
- Preserve layout while focus changes; update detail without moving the grid.
- Let controller cursor movement support non-linear layouts, but tune speed, acceleration, and target acquisition.
- Use progressive disclosure for deep item information and actions.
- Preserve the player's last useful focus when returning from item detail.

## Interaction details

- Cursor focus, selected item, equipped item, and compare target must remain distinct.
- Tooltip delay should avoid flicker without making rapid browsing feel slow.
- Loading or remote inventory updates should not accept duplicate equip or dismantle actions.
- Destructive actions need clear hold or confirm feedback and interruption handling.
- Mouse takeover and controller takeover should not leave two visible focus systems competing.

## What not to copy

Do not copy exact cursor, grid geometry, rarity colors, item cards, icons, terminology, sounds, typography, or branded visual language. Cursor-driven controller UI is not automatically suitable for every grid; D-pad spatial focus may be faster for smaller inventories.

## Implementation checklist

- Define focus, selected, equipped, locked, new, and compare markers.
- Test grid edges, wrap rules, scrolling, and return focus.
- Tune controller cursor acceleration and snapping with actual target sizes.
- Test item load, equip, compare, destructive action, and error states.
- Test long names, large inventories, and delayed data.
- Capture pointer and controller states separately.

## Verification notes

- Source status: `seed-observation`.
- Pin exact UI release because live-service inventory details may change.
- Record platform and input method for every source.
