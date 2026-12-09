# Genre and Camera Archetypes

These are defaults, not universal laws. Override them when the game's core loop demands a different density, but record the reason.

## Action, FPS, and Third-person Exploration

- Protect the center and lower-middle playfield.
- Keep one primary persistent HUD cluster and at most one small secondary cluster.
- Prefer contextual prompts and transient objective updates.
- Put lore, inventory, map, and long controls behind blocking or collapsible surfaces.
- Typical persistent coverage target: under roughly 20–25% of desktop viewport.
- Prioritize health, ammo or resource, immediate objective, interaction, and danger.
- Test pointer lock, camera look, aim, and modal transitions aggressively.
- Relevant cases: diegetic survival, peripheral combat HUD, illustrated action reward.

## Action RPG and Loot Inventory

- Separate combat HUD from deep inventory density.
- Use rarity, comparison, equip status, requirements, and valid actions with more than color alone.
- Preserve focus and comparison context across grid movement.
- Avoid showing all item metadata at once; use progressive disclosure.
- Support fast controller navigation and predictable back behavior.
- Relevant cases: controller-first inventory and illustrated reward selection.

## Turn-based Tactics and Strategy

- Higher density is acceptable because selection, preview, and planning are core verbs.
- Prioritize deterministic state preview, target validity, cost, range, initiative, and consequences.
- Keep the board readable; panels should respond to current selection rather than remain equally expanded.
- Use hover or focus previews that revert cleanly.
- Relevant case: tactical state-preview clarity.

## Card and Deck-building Games

- Cards are both information and controls; make hover, focus, selection, targeting, cost, disabled, and drag states unambiguous.
- Preserve the hand, target, resource, and turn context while inspecting details.
- Use stable fan or grid geometry; do not let hover movement hide neighboring costs or labels.
- Touch needs inspect-then-confirm patterns when hover is unavailable.
- Relevant case: card selection and target feedback.

## Racing and High-speed Sports

- Place critical information in peripheral but rapidly scannable zones.
- Use stable numerals, high contrast, clear lane or route cues, and short-lived event feedback.
- Avoid center-screen text during high-speed control unless it is urgent.
- Test motion blur, bright environments, ultrawide, and accessibility settings.
- Relevant case: peripheral racing HUD.

## Management, Simulation, and Builder Games

- Dense UI is often appropriate, but it must map to player verbs, selection context, and simulation state rather than generic dashboard cards.
- Use layers, modes, filters, and inspectors with a consistent information architecture.
- Keep the world visible enough to understand the effect of changes.
- Support keyboard shortcuts, tooltips, pause or speed controls, and large data ranges.
- Avoid opening every panel at startup.

## Cozy, Social, and Life Simulation

- Favor forgiving timing, clear confirmations, friendly motion, and low-threat error states.
- Use soft hierarchy without sacrificing focus visibility or text contrast.
- Make hold, craft, place, gift, and confirm actions explicit.
- Avoid excessive urgency animation or aggressive warning colors.
- Relevant case: soft-touch low-stress UI.

## Horror and Stealth

- Low information may be intentional, but ambiguity must serve tension rather than hide basic controls.
- Use diegetic or minimal HUD only when players can still read health, threat, and interaction state.
- Avoid bright persistent chrome that breaks atmosphere.
- Test dark scenes, motion, grain, bloom, and low-contrast environments.
- Provide accessibility alternatives to audio-only or color-only threat cues.

## Mobile Action

- Reserve thumb zones for movement and action controls; keep objectives and status outside gesture regions.
- Use touch-down feedback, forgiving hit areas, safe-area insets, and contextual controls.
- Collapse secondary information before covering the playfield.
- Test different aspect ratios and interrupted gestures.
- Do not copy desktop hover patterns into touch UI.

## Diegetic and World-space UI

- Use only when spatial placement or fiction materially improves the experience.
- Keep critical text readable across camera distance, angle, lighting, depth, and motion.
- Avoid forcing settings, long inventory, or accessibility-sensitive content into 3D space when DOM or screen-space UI is clearer.
- Define occlusion, camera, input, and fallback behavior.
- Relevant case: diegetic survival HUD.
