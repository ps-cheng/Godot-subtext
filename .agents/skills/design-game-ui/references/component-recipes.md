# Component Feedback Recipes

Use these as semantic starting points, not as a universal skin. Adapt values to the visual-direction lock and target input model.

## Primary Button

- Idle: clear action label and stable depth.
- Hover: slight brightness or edge wake; at most 1px lift.
- Focus: explicit ring, bracket, cursor, or underlay that remains visible without a pointer.
- Pressed: 1–3px downshift, depth compression, 0.97–0.99 scale, faster timing than hover.
- Selected: generally not applicable unless the button is also a mode toggle.
- Disabled: remove elevation and action cues; keep the label readable; explain why when useful.
- Loading: preserve width, block duplicate input, show progress or activity without losing the label context.
- Confirm: short accent pulse, sound, or haptic after the action is accepted.

## Secondary and Destructive Buttons

Secondary controls should have lower baseline contrast but equally clear focus. Destructive controls should not rely on red alone; use label, icon, placement, and confirmation when consequences are significant.

## Inventory Slot

- Keep the grid stable; never move neighboring slots on hover.
- Hover: edge wake and mild icon lift.
- Focus: visible controller cursor or bracket beyond the slot edge.
- Pressed: short compression; avoid large button-like travel.
- Selected: persistent corner marker, underlay, check, or equipped badge.
- Dragging: raise depth, preserve source placeholder, expose valid targets.
- Invalid drop: short recoil and denied feedback.
- Locked: show lock reason or unlock condition, not only grayscale.
- Empty: distinct from disabled; it may still accept drops.

## Tabs and Segmented Controls

- Hover: label or local edge emphasis.
- Focus: explicit navigation marker.
- Pressed: minimal compression.
- Selected: stable indicator that does not shift layout.
- Changing tabs: preserve focus when possible and announce the content change.
- Do not animate the entire screen for routine tab changes unless the game's motion language requires it.

## Cards and Reward Choices

- Hover or focus: raise hierarchy through edge, depth, title, or art emphasis.
- Selected: persistent marker and a clear next action.
- Locked: state why the choice is unavailable.
- Compare mode: keep shared values aligned and highlight differences.
- Reward confirmation: use stronger motion only after commitment, not while browsing.
- On small screens, avoid hover-dependent tooltips; use tap-to-inspect then confirm.

## Slider

- Hover or focus: emphasize thumb and current value.
- Dragging: enlarge the thumb slightly and keep the value visible.
- Gamepad: show step changes immediately and support accelerated repeat carefully.
- Audio settings: provide a live preview without creating uncontrolled sound spam.
- Do not make the track too decorative to reveal the current value.

## Toggle and Checkbox

- Press: compress before state travel.
- Change: combine motion with icon or label; do not communicate on/off through color alone.
- Focus: independent focus ring or cursor.
- Disabled: keep current state legible.
- Avoid ambiguous decorative switches when a simple checkbox better communicates the setting.

## Tooltip

- Delay enough to avoid flicker while scanning, but not enough to slow deliberate navigation.
- Anchor without covering the focused object or critical playfield.
- Keep item name, key value, comparison, and action hint in a consistent order.
- Prevent viewport clipping and support long localization.
- Close or reposition when the source disappears, scrolls, or changes state.
- For controller grids, avoid a tooltip that forces excessive eye travel on every focus step.

## Modal and Blocking Overlay

- Release pointer lock or gate camera input before the modal becomes interactive.
- Move focus to the first meaningful control or modal container.
- Trap focus only while truly blocking.
- Provide cancel, close, and escape behavior according to platform conventions.
- Dim or blur the scene enough for readability without erasing useful context.
- Prevent background click, scroll, gameplay actions, and duplicate modal stacking.
- Restore prior input mode and meaningful focus on close.

## HUD Meter

- Use shape, icon, direction, and text in addition to color for critical resources.
- Animate value changes with controlled lag or damage preview when it improves comprehension.
- Avoid constant pulsing at normal state.
- Reserve strong flash, shake, vignette, or audio for threshold changes.
- Keep frequently read numbers stable and aligned.
- Consider hiding non-critical meters at full value when the genre benefits from low chrome.

## Reticle and Target Feedback

- Keep the central footprint minimal.
- Separate aim state, valid target, hit confirm, critical hit, blocked, out-of-range, and interaction target.
- Use brief changes that do not obscure the target.
- Ensure color remains visible over varied backgrounds and offer alternatives for color-vision needs.
- Do not attach text-heavy tooltips to the reticle during active aiming.

## Notification and Toast

- Define priority lanes: routine, objective, reward, warning, critical.
- Limit simultaneous messages and provide queue or merge behavior.
- Keep routine messages peripheral and transient.
- Allow important messages enough time for reading and localization.
- Do not cover the reticle, player character, subtitles, or core controls.
- Use audio only for priority changes that merit interruption.

## Radial Menu

- Define dead zone, selection threshold, cancel region, and release-to-confirm behavior.
- Keep labels readable at angle and distance.
- Show a strong current wedge without moving the whole wheel.
- Support stick, pointer, and touch deliberately; do not assume one geometry feels identical across devices.
- Pause or slow gameplay only when the design requires it and communicate that state.
