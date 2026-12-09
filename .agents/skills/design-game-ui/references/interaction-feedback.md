# Interaction Feedback System

## Contents

- State semantics
- Feedback channels
- Timing and motion
- Pointer, keyboard, gamepad, and touch
- Audio and haptics
- Reduced motion
- Implementation rules

## State Semantics

Do not collapse different meanings into one glow state.

| State | Meaning | Persistence |
|---|---|---|
| Idle | available, not targeted | persistent baseline |
| Hover | pointer is over the target | transient |
| Focus-visible | keyboard or gamepad navigation target | persistent until navigation moves |
| Pressed | input is physically held or activated | very short |
| Selected | value, item, tab, or loadout is chosen | persistent game state |
| Disabled | action is unavailable | persistent until condition changes |
| Loading | action is processing and duplicate activation is blocked | bounded asynchronous state |
| Success | action completed | short confirmation |
| Error | action failed or input is invalid | short corrective feedback |
| Attention | system asks the player to notice a state | periodic and restrained |

Focus indicates where the next confirm action will occur. Selection indicates what is already chosen. Both may coexist.

## Feedback Channels

Combine two or three channels for important controls; do not use every channel at once.

| Channel | Hover | Focus | Pressed | Selected | Disabled |
|---|---|---|---|---|---|
| Brightness | slight lift | optional | slight reduction | stable accent | reduced contrast |
| Edge | wake or sharpen | explicit ring/cursor | compress | persistent marker | softened |
| Depth | 0–1px rise | stable | 1–3px down | stable | flattened |
| Scale | 1.00–1.01 | stable | 0.97–0.99 | stable | stable |
| Icon | subtle emphasis | focus marker | compress | check/equip marker | low emphasis |
| Audio | optional soft tick | navigation tick | down-click | confirm | usually none |
| Haptic | usually none | optional | light | confirm | none |

Use a visual channel in every required state. Audio and haptics must supplement rather than replace visual feedback.

## Timing and Motion

Suggested starting ranges:

- press down: 45–90ms
- release or confirm: 70–130ms
- hover or focus transition: 80–150ms
- tooltip: 120–200ms
- drawer or panel: 180–300ms
- major reward reveal: 300–650ms
- invalid shake: 140–240ms total

Use one motion vocabulary per game. Mechanical UI may use fast linear compression and stepped release. Soft or cozy UI may use mild overshoot and longer easing. Tactical UI should favor immediate state clarity over decorative easing.

Functional feedback must begin within the same frame or immediately after input. Do not delay a press response until a server result arrives; show pressed or loading first, then success or error.

## Pointer

- Restrict hover styles to devices that support hover when possible.
- Keep targets stable under the pointer; avoid large hover movement.
- Do not make essential information appear only on hover without a focus or touch path.
- Use cursor changes only when they reinforce the interaction model.
- Prevent pointer events from reaching the playfield through a blocking overlay.

```css
@media (hover: hover) and (pointer: fine) {
  .control:hover:not(:disabled) { /* hover feedback */ }
}
```

## Keyboard and Gamepad

- Provide an explicit visible focus state independent of pointer hover.
- Define focus order spatially for grids, radial menus, and non-linear layouts.
- Preserve the last meaningful focus when returning from a child surface.
- Define confirm, cancel, tab, shoulder, page, and stick behavior through game actions rather than scattered physical key checks.
- Avoid focus traps unless the surface is a blocking modal; even then, provide a deterministic cancel path.
- Prevent focus from landing on hidden, disabled, or off-screen controls.
- For cursor-driven gamepad interfaces, tune acceleration, snapping, target size, and tooltip delay.

## Touch

- Do not rely on hover.
- Provide immediate touch-down feedback before touch-up activation.
- Respect safe-area insets and thumb reach.
- Separate camera-drag, virtual-stick, and UI-control regions.
- Enlarge hit targets without visually inflating every icon.
- Handle cancelled touches and gestures that leave the target.
- Avoid long press for primary actions unless the hold duration and progress are visible.

## Audio and Haptics

Define semantic events rather than component-specific files:

```text
ui.navigate
ui.press
ui.confirm
ui.cancel
ui.denied
ui.open
ui.close
ui.reward
ui.warning
```

Rules:

- throttle navigation sounds when focus moves rapidly
- avoid stacking duplicate sounds from nested controls
- synchronize sound with the visible state transition
- use stronger haptics for confirm, danger, or reward, not routine hover
- respect platform and user settings for UI volume and vibration
- never make audio the only confirmation channel

## Reduced Motion

When reduced motion is enabled:

- remove decorative travel, bounce, parallax, looping attention animation, and large scale changes
- retain immediate state changes through color, edge, opacity, or static markers
- keep essential progress and timing feedback understandable
- do not simply slow every animation; eliminate non-essential motion

## Implementation Rules

- Use shared tokens for duration, easing, press depth, focus edge, and disabled treatment.
- Prefer transforms and opacity over layout-affecting properties.
- Do not change border width, font size, content dimensions, or surrounding layout between states.
- Use `aria-disabled`, native `disabled`, focus management, and semantic elements where DOM UI is used.
- Pair `:hover` with `:focus-visible` or an explicit gamepad-focus attribute.
- Pair `:active` with a programmatic `data-pressed` state when held input may outlive the browser pseudo-state.
- Block duplicate activation during loading.
- Handle interrupted open and close transitions without leaving input ownership inconsistent.
- Test fast repeated input, direction reversal, alt-tab, resize, pointer-lock loss, and controller disconnect where relevant.
