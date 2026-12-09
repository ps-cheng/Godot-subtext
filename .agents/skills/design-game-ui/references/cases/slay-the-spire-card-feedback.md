# Slay the Spire — Card Selection and Target Feedback

> Study status: seed observation. Use this case to study card affordance and target-mode communication.

## Why study it

This case is useful for card, ability, and command interfaces where the same object must be readable, inspectable, selectable, draggable or targeted, disabled by resource, and committed. It shows how hand geometry and direct manipulation can coexist with combat context.

## Transferable patterns

- Keep cost, identity, and primary effect readable in the hand before inspection.
- Use lift, edge, or scale to expose the current card without destabilizing the entire hand.
- Separate inspect, select, target, and commit states.
- Show why a card is unavailable through cost, state, and feedback, not grayscale alone.
- Keep the target relationship visible during drag or target mode.
- Support touch with inspect-then-confirm when hover does not exist.

## Interaction details

- Hover or focus should reveal detail without committing.
- Press or select should enter a clear target mode for targeted actions.
- Invalid targets should reject immediately and preserve the card state.
- Cancel should return the card to a stable hand position.
- Resource changes should update disabled states without layout jumps.
- Fast pointer movement should not create excessive card animation or sound spam.

## What not to copy

Do not copy exact card frames, fonts, illustrations, energy symbols, target line, hand curve, sounds, or combat layout. Avoid large hover lift when it hides neighboring costs or conflicts with mobile touch.

## Implementation checklist

- Define inspect, selected, targeting, valid target, invalid target, committed, and disabled states.
- Keep card geometry stable across pointer and controller input.
- Test insufficient resource, no valid target, cancelled drag, and rapid hand changes.
- Provide a touch inspect-confirm flow.
- Throttle navigation and hover sounds.
- Capture hand idle, focus, target mode, invalid, and commit states.

## Verification notes

- Source status: `seed-observation`.
- Pin platform because pointer, controller, and mobile interactions may differ.
- Observe both targeted and non-targeted cards.
