# Game UI QA Rubric

## Critical Failures

Any critical failure blocks a production-ready claim:

- gameplay or camera input fires under a blocking UI
- no deterministic cancel, close, or escape path exists
- target input method cannot reach a primary action
- focus is invisible, trapped incorrectly, or restored to an invalid target
- critical playfield content is obscured during normal control
- touch UI relies on hover for essential information or activation
- supported viewport has clipping, overlap, unreachable controls, or unsafe-area collision
- generated asset contains dynamic text, unintended logo, severe transparency error, or mismatched family geometry
- critical state is communicated only by color or audio
- disabled control appears active or accepts input
- loading state permits destructive duplicate activation
- screenshots or visual validation are claimed but not actually produced

## 100-point Score

### Visual direction and coherence — 15

- 0–5: mixed styles, arbitrary effects, placeholder appearance
- 6–10: mostly coherent with visible inconsistencies
- 11–15: clear fantasy, material, shape, type, icon, and effect hierarchy

### Information hierarchy and playfield protection — 15

- 0–5: equal-weight panels or major obstruction
- 6–10: readable but occasionally dense or poorly disclosed
- 11–15: critical information is immediate and secondary content is contextual

### Asset quality and integration — 15

- 0–5: placeholders, style drift, poor scaling, baked text
- 6–10: useful assets with minor optical or compression issues
- 11–15: coherent family, correct scale, alpha, padding, nine-slice, preload, and fallback

### Interaction state completeness — 20

Score applicable idle, hover, focus, pressed, selected, disabled, loading, success, error, and attention behavior. Deduct heavily when focus, disabled, or loading is absent.

### Input and state ownership — 15

Evaluate pointer, keyboard, gamepad, touch, modal, pause, camera, focus restoration, and interrupted transitions required by the project.

### Motion, audio, and haptic feel — 10

Evaluate timing, semantic strength, consistency, reduced motion, throttling, and whether feedback begins immediately.

### Responsive and accessibility quality — 10

Evaluate supported viewport sizes, safe areas, localization, large text, contrast, non-color cues, and input alternatives.

## Passing Threshold

Use both conditions:

```text
score >= 82 / 100
AND no critical failure
```

A lower score may still be acceptable for an explicit prototype, but label it as prototype quality and list the missing production passes.

## Screenshot Matrix

Capture only applicable states, but do not rely on one beauty shot:

| Area | Required examples |
|---|---|
| Gameplay | normal, danger or low resource, contextual prompt |
| Controls | hover, press, focus, selected, disabled |
| Async | loading, success, error |
| Overlays | inventory or map, modal, pause or settings |
| Inputs | pointer, keyboard, gamepad, touch as supported |
| Viewports | primary desktop, low-height desktop, mobile, ultrawide if supported |
| Accessibility | reduced motion, large text or high contrast when provided |

## Review Method

1. Inspect code and state ownership.
2. Run the game and exercise primary verbs.
3. Capture representative states over the actual scene.
4. Compare screenshots for hierarchy, obstruction, geometry stability, and family coherence.
5. Run static audits and repository tests.
6. Record failures by severity with reproduction steps and owning subsystem.
7. Fix critical and high-severity issues.
8. Recapture evidence after the fix.

## Reporting Format

```text
Finding: concise player-visible problem
Severity: critical / high / medium / low
State and viewport: exact context
Reproduction: actions required
Impact: decision, control, readability, accessibility, or trust
Likely owner: input / state / layout / asset / motion / renderer
Evidence: screenshot, test, or file path
Resolution: fixed / deferred with reason
```
