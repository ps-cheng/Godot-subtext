# Game UI QA Report — surface separation

## Scope

- Task: **audit + polish**, not a new UI/art direction.
- Surfaces: sessions rail, transcript, caller identity card, inspector/drawer and its section headers, draft-choice tray, full-width IRIS reasoning zone. Board/file surfaces regression-checked, not redesigned.
- Baseline: `cd98874` on `main`, captured **before source edits**. After: this report's accompanying commit.
- Engine: Godot **4.6.1**, Compatibility/OpenGL, Windows / RTX 3060 Ti. Import first; visual captures **non-headless**.
- Viewports: **1920×1080, 1280×720, 900×700, 520×760**, plus **1024×720** to cover MEDIUM (1280 is still WIDE).
- Inputs: desktop keyboard/mouse, actual engine pointer-down capture, programmatic focus and existing input-event regression tests. No hardware touch/controller certification.
- Evidence directories (repo-relative, intentionally gitignored): `tests/screenshots/surface_before/`, `tests/screenshots/surface_after/`.

## Design Direction

- Fantasy/metaphor: IRIS's internal communications terminal — public transcript recessed beneath cold equipment rails, private reasoning on a separate full-width band; physical corkboard for inference.
- Locked composition, colorful portraits, presence cues, right-aligned IRIS / left-aligned human messages, fonts and 13px minimum retained.
- Broad opaque blue-grey **value steps**, **6px dark seams**, structural rims, raised caller plate and draft tray. No new semantic palette, gradients, noise, token effects, generated art or UI stack.
- References (skill seed studies, not claims of direct game capture): **Dead Space** — fictional equipment depth and stable spatial anchors, not holograms; **Slay the Spire** — pre-commit cost clarity / unavailable states, not card art or hand layout.
- Tokens: `scripts/ui/ui_theme.gd`; decisions: `visual-direction-lock.json`; surface/input states and explicit legacy exceptions: `ui-surface-inventory.json`.

## Verification Summary

| Area | Status | Evidence |
|---|---|---|
| Functional state | Pass | All 13 `tests/*_test.gd` scripts + `run_story.gd -- prologue` + `ui_smoke.gd`, final run 15/15 exit 0 |
| Visual coherence | Pass, scoped | Personally viewed color captures, greyscale and 5px blur sheets at all five sizes; surfaces persist without hue/motion |
| Interaction states | Pass, scoped | Selected sessions; `focus_1280x720`, `hover_1280x720`, actual held `press_1280x720`, `disabled_1280x720`; board success / unlocked choice images |
| Input ownership | Existing behavior retained | Capture, board drag, popup, thought and session tests; explicit hybrid exceptions and focus debt below |
| Responsive layout | Pass | New `surface_separation_test.gd`: repeated WIDE→WIDE shrink, MEDIUM, narrow/drawer, grow→shrink; long overflowing human/IRIS messages and cost columns |
| Assets | Unchanged | Existing portrait alpha/pop-out, logo, procedural icons and corkboard; no asset generation/replacement required |
| Reduced motion | Pass | Static captures use R behavior; `thought_box_test.gd`, `board_test.gd`, `polish_test.gd` cover instant/reduced behavior; existing motion/SFX unchanged |
| Text comparison contrast | Pass | Draft costs now use existing TEXT token: 7.11:1 idle, 5.67:1 hover; regression requires ≥4.5:1. Existing stamp/minimum-size tests pass |
| Source hygiene | Pass | JSON parses; `git diff --check`; no `project.godot` change |

### Commands

Executable: `D:/Godot/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe`.

```text
Godot --headless --path . --import
Godot --path . -s res://tests/screenshot_polish.gd
Godot --path . -s res://tests/screenshot_surfaces.gd -- phase=before|after
python -I tools/ui_surface_diagnostics.py tests/screenshots/surface_after
Godot --headless --path . -s res://tests/<each *_test.gd>
Godot --headless --path . -s res://tests/run_story.gd -- prologue
Godot --headless --path . -s res://tests/ui_smoke.gd
```

Before was captured before edits, not regenerated from the new theme. `screenshot_polish.gd` outputs were copied into each phase directory immediately after its run. The newer surface harness supplies the matched long-reply and MEDIUM/drawer comparisons. Its press capture temporarily disconnects commit callbacks, injects a real engine mouse-down/up, then restores callbacks; gameplay activation is covered separately by smoke/input tests.

Final test logs: `tests/screenshots/surface_after/logs/` (`import.log`, one log per test). Negative fixtures intentionally print parser/mood errors; some existing tests report ObjectDB-at-exit warnings. All final exit codes are zero. An earlier timing-sensitive thought reveal assertion failed once and passed on rerun and in the complete final run; no gameplay timing changes made.

## Screenshot Matrix (personally inspected)

For each required size `S` = `1920x1080`, `1280x720`, `900x700`, `520x760`:

| State | Before | After |
|---|---|---|
| Narrative chat + choices + portrait | `surface_before/polish_chat_S.png` | `surface_after/polish_chat_S.png` |
| Matched long right-aligned reply | `surface_before/chat_S.png` | `surface_after/chat_S.png` |
| Greyscale + blur side-by-side | `surface_before/diagnostics/check_S.png` | `surface_after/diagnostics/check_S.png` |

All paths above are under `tests/screenshots/`. Additional evidence:

- MEDIUM: both `surface_{before,after}/chat_1024x720.png`; `surface_after/diagnostics/check_1024x720.png`.
- Drawer: both phases' `drawer_900x700.png`, `drawer_520x760.png`; after drawer grayscale/blur also generated in `diagnostics/`.
- States: after `focus_1280x720.png`, `hover_1280x720.png`, `press_1280x720.png`, `disabled_1280x720.png`.
- Populated inspector + new inference unlock: `surface_after/polish_unlock_1280x720.png`.
- Preserved corkboard / success spotlight: `surface_after/polish_board_1280x720.png`.
- Calendar and LYCORIS regression captures: `surface_after/polish_{calendar,lycoris}_S.png` (generated for all four sizes).

Greyscale uses Pillow luminance conversion **without contrast enhancement**; squint images add a **5px Gaussian blur at native resolution** before sheet scaling. Inspected result: the transcript stays a dark well; left navigation, right equipment rail, upper identity plate, local draft tray and bottom reasoning band remain recognizable masses. At 520px the tray still yields to the protruding portrait; cost columns and scrollbar clearance stay inside the chat. These are diagnostic artifacts, not game assets.

## Score

Rubric: `.agents/skills/design-game-ui/references/qa-rubric.md`. Subjective scoped audit, not a measured player study.

| Category | Before | After | Reason |
|---|---:|---:|---|
| Visual direction and coherence | 12/15 | 14/15 | One fictional terminal material/depth family; preserved art contrast |
| Hierarchy and playfield protection | 8/15 | 14/15 | Six surfaces now separate by value, seams and framing; drafts clearly a local decision stage |
| Asset quality and integration | 13/15 | 13/15 | Existing art retained; no unsupported generated-asset claims |
| Interaction state completeness | 14/20 | 17/20 | Visible focus rings for standard/tool/file controls; session selection distinct from focus; retained draft states |
| Input and state ownership | 9/15 | 9/15 | Existing overlay/focus conventions unchanged, debt remains |
| Motion, audio, haptic feel | 9/10 | 9/10 | Existing restrained motion, reduced-motion and semantic SFX preserved; no haptics required |
| Responsive and accessibility | 5/10 | 9/10 | Fixed stale bubble minimums, reserved scrollbar lane; comparison-critical cost contrast preserved on brighter choices |
| **Total** | **70/100** | **85/100** | **+15**, mostly structural separation and resize correctness |

Critical failures: **baseline clipping/overlap fixed on the six primary surfaces**. Global critical-failure clearance is **not claimed**: an existing transient popup can retain offscreen coordinates across rapid resize (finding 5), and legacy overlay focus/input exceptions still need a dedicated pass. This is **not full production-readiness certification**; touch/gamepad are not shipping-tested here. A numeric score alone does not waive the rubric's production gate.

## Findings

### 1. Structural surfaces merge into one near-black field

- Severity: high.
- State/viewport: normal gameplay, all sizes; strongest in wide three-column layout.
- Reproduction: read chat with choices showing; squint or remove hue.
- Impact: weak orientation between sessions, transcript, tools, private reasoning and unsent decisions.
- Owner: theme / framing.
- Evidence: before/after `polish_chat_*`, `diagnostics/check_*`.
- Resolution: **fixed** — distinct opaque values, 6px seams, rail rims, identity plate, section bands, brighter framed draft tray and private reasoning fill. No added toolbar height or per-row data boxes.

### 2. Right-aligned IRIS output touches scrollbar; shrinking can push chat beneath inspector

- Severity: critical layout defect at supported sizes.
- State/viewport: 1280×720 with vertical overflow; also long replies after 1920→1280/520 resize.
- Reproduction: long IRIS reply, resize down within WIDE; bubble custom minimum propagates upward before containers reflow.
- Impact: cut reply/header/choice cost text and broken column separation.
- Owner: bubble sizing / container minimum-size invalidation.
- Evidence: baseline surface harness logged 1280 chat width **1106px for a 720px allocation**; after allocation is **714px** (new 6px seam). New stress test asserts actual bounds and ≥12px IRIS-to-scrollbar clearance at all sizes.
- Resolution: **fixed** — cap using allocated width, subtract scrollbar minimum width, reserve 12px lane, refit all bubble IDs before layout and bounded retry after deferred minimum-size updates. Original left/right message semantics retained.

### 3. Generic/tool/file focus was invisible; session selection only used opacity

- Severity: medium.
- State/viewport: keyboard focus / session review.
- Reproduction: focus a tool or file, compare with currently selected session.
- Impact: uncertainty about confirm target versus selected record.
- Owner: theme / session presentation.
- Evidence: focus styles + `surface_separation_test.gd`; after state screenshots.
- Resolution: **fixed within touched families** — independent 2px focus rings; selected session inset plate/left marker. Choice-specific focus already existed and is retained.

### 4. Brighter drafts could lower cost contrast

- Severity: medium (found during this pass, not shipped baseline behavior).
- State: hover on newly raised draft fill.
- Impact: comparison-critical Token cost must not become decorative metadata.
- Owner: theme.
- Evidence: luminance check and regression assertions.
- Resolution: **fixed before final capture** — reuse TEXT for cost labels, ≥4.5:1 at rest and hover; disabled costs remain warning-red per existing behavior.

### 5. Existing live feedback popup can keep its old position after resize

- Severity: medium transient defect; blocks a global no-clipping certification.
- State/viewport: a successful inference popup remains alive while rapidly resizing to 520×760 and opening the calendar.
- Reproduction: run the multi-size polish harness; infer, resize during the 1.5-second popup lifetime, open file.
- Impact: transient feedback may extend past the right window edge; primary chat/choice surfaces are not affected.
- Owner: `FeedbackPopups` resize/reposition behavior (unchanged in this pass).
- Evidence: `surface_after/polish_calendar_520x760.png`; the file grid's intentional horizontal scrolling is separate from this popup defect.
- Resolution: **deferred**, existing feedback lifecycle scope; record rather than hide the contaminated regression screenshot or claim all overlays are production-ready.

## Remaining Limitations

- **Legacy focus/input debt (medium, separate scope):** overlays do not consistently transfer/trap/restore focus; H/Space/Enter have existing hybrid behavior (private thought advancement may remain active over file/history/drawer). The inventory records these exceptions explicitly. They were not silently redesigned in a surface-separation task.
- **Keyboard-only hint access (existing):** hint button uses `FOCUS_NONE`; no dedicated hint shortcut. Pointer remains required for that secondary action. A complete keyboard-accessibility pass should address this with the overlay focus work.
- Very dim empty-state text and nonessential metadata remain intentionally subordinate. Critical stamps and choice costs were checked, not a global contrast-mode redesign.
- Narrow calendar horizontal-discovery hint remains deliberately rejected by the locked prior review; no auto-scroll to evidence added.
- No hands-on physical touch/gamepad, screen-reader, 4K/HiDPI display or subjective SFX-listening certification. Existing engine tests exercise motion/state logic, not human feel.
- Screenshot PNGs/logs are gitignored local evidence. Committed capture/diagnostic scripts reproduce them; archive the directories externally if durable review artifacts are needed.
