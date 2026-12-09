# Forza Horizon — Peripheral High-speed HUD

> Study status: seed observation. Analyze high-speed scanning and peripheral placement rather than branded broadcast styling.

## Why study it

This case is useful when players cannot stop to read. Racing and fast sports interfaces must keep speed, route, position, event state, and warnings readable over rapidly changing environments without pulling attention away from control.

## Transferable patterns

- Keep critical numerals stable in location and alignment.
- Place route and immediate control cues near the driving focus without covering hazards.
- Use peripheral clusters for persistent status and short center feedback only for urgent events.
- Increase shape and contrast clarity before increasing panel size.
- Separate persistent race data from transient score, challenge, and reward feedback.
- Test against bright sky, dark road, motion blur, weather, and ultrawide compositions.

## Interaction details

- Value changes should update immediately without shifting digit width.
- Event feedback should enter and clear predictably without stacking over route cues.
- Warning states need short, strong feedback and non-color signals.
- Menus opened during driving must define pause, slowdown, or input gating.
- Accessibility options may need alternate route, contrast, and information-density modes.

## What not to copy

Do not copy exact tachometer, route line, typography, brand colors, map styling, iconography, broadcast layout, or event animation. Do not use peripheral placement for information that demands prolonged reading.

## Implementation checklist

- Use tabular numerals and fixed value containers.
- Define persistent, transient, warning, and reward lanes.
- Test at maximum speed and in visually difficult environments.
- Verify route cues do not cover road hazards.
- Test ultrawide and low-height screens.
- Capture normal drive, turn cue, warning, event update, and menu-open states.

## Verification notes

- Source status: `seed-observation`.
- Pin a specific series entry and UI configuration before source verification.
- Record camera mode because cockpit and chase views change safe zones.
