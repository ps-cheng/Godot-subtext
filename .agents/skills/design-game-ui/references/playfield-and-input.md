# Playfield Protection and Input Ownership

## Surface Classes

### Persistent gameplay HUD

Visible during normal control. Keep its footprint and motion restrained.

### Contextual or transient UI

Appears because of location, target, state, tutorial step, danger, reward, or objective change. Dismiss automatically or when context ends.

### Blocking overlay

Inventory, map, dialog choice, upgrade screen, confirmation, or another surface that owns most player input. It must define whether simulation pauses.

### Pause or meta UI

Pause, settings, main menu, loadout, character select, results, and account-level surfaces. These may use more screen space because direct gameplay is suspended or not active.

## Input Ownership Matrix

Create a matrix for every major state:

| State | Input owner | Simulation | Camera | Pointer lock | Initial focus | Cancel |
|---|---|---|---|---|---|---|
| Gameplay | game | running | enabled | on if required | none | pause/back |
| Inventory | UI | project-specific | disabled | released | last or first slot | close |
| Dialog | UI or hybrid | project-specific | gated | released | first response | skip/back if allowed |
| Pause | UI | paused | disabled | released | resume | resume |
| Results | UI | stopped | disabled | off | continue | defined by flow |

Do not use “UI” as a vague owner. Enumerate allowed actions in hybrid states.

## Playfield Safe Zones

For action games, identify:

- aiming or target zone
- player-character silhouette zone
- movement and terrain-reading zone
- subtitle and dialog zone
- touch joystick and action zones
- platform safe areas, notch, and overscan

A visual safe zone is not only empty space. It must remain free of high-contrast motion, flashing notifications, and large focus travel that competes with play.

## Modal Transition Order

Open a blocking surface in this order:

1. accept the open action once
2. gate gameplay actions
3. release pointer lock or stop camera drag
4. store prior focus and input mode
5. render the surface and backing layer
6. move focus to a meaningful target
7. complete the visual open transition

Close in the inverse logical order:

1. accept close once
2. stop UI interaction and pending repeat
3. run the required close transition
4. remove the blocking layer
5. restore prior meaningful focus or gameplay mode
6. reacquire pointer lock only through a platform-valid user gesture when required
7. resume simulation and actions according to design

Handle interrupted transitions and rapid open-close input without leaving both layers active.

## Focus Management

- Use spatial navigation for grids and radial layouts, not only DOM order.
- Preserve last focus per surface when it improves repeated use.
- Do not restore focus to a removed or now-disabled element.
- Show focus before accepting confirm input after a surface opens.
- Provide a deterministic default when no prior focus exists.
- Keep focus markers visible over animated or generated backgrounds.
- Test keyboard, D-pad, analog stick, mouse takeover, touch takeover, and device disconnect.

## Pointer Lock and Camera Control

- Never leave drag-look, pointer-lock look, fire, or interact active under a pointer-driven blocking overlay.
- Make camera state transitions explicit rather than relying on component mount side effects.
- Treat browser pointer-lock reacquisition constraints as part of the UI flow.
- If gameplay continues behind a non-blocking HUD, ensure UI hit regions do not create accidental dead zones.
- For world-space UI, decide whether the pointer controls camera, cursor, raycast, or a mode switch; never leave the mode ambiguous.

## Responsive Protection

- Collapse, abbreviate, or defer secondary content before shrinking critical targets below usable size.
- On mobile, preserve touch regions and safe-area insets before decorative framing.
- On ultrawide, avoid stretching HUD clusters so far apart that scanning becomes slow.
- On low height, prioritize vertical economy and prevent bottom controls from colliding with subtitles or browser chrome.
- Test long strings, large text, and dynamic font scaling.
