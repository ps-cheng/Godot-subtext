# Reference Case Workflow

## Purpose

Build a diverse library of proven UI patterns without turning the skill into a screenshot archive or imitation engine. Each case should teach a distinct decision pattern, interaction model, information architecture, or quality technique.

The machine-readable catalog is `case-library.json`. Individual studies live under `cases/`.

## Select Cases During a UI Task

1. Identify the target problem: combat HUD, inventory, card targeting, tactical preview, high-speed readability, diegetic display, expressive menu, cozy feedback, or another concrete need.
2. Query `case-library.json` by `genre`, `surfaces`, `strengths`, and `pattern_tags`.
3. Read one primary case and at most two complementary cases.
4. Extract neutral patterns and constraints.
5. Reject branded motifs, exact composition, proprietary assets, and patterns that conflict with the target game's input or fantasy.
6. Record the selected patterns in the design decision snapshot.

Do not combine cases only because each looks attractive. Every selected case must solve a named problem.

## Add a New Case

Use:

```bash
python3 scripts/new_reference_case.py \
  --library references/case-library.json \
  --title "Product — Study Focus" \
  --product "Product" \
  --genre "genre" \
  --surface "surface" \
  --strength "strength" \
  --tag "pattern-tag" \
  --added-in "0.2.0"
```

Then complete every section in the generated Markdown file and run:

```bash
python3 scripts/validate_reference_cases.py references/case-library.json
```

## Evidence Standard

Prefer evidence in this order:

1. direct hands-on capture from a legally obtained copy
2. official screenshots, manuals, accessibility pages, patch notes, or developer presentations
3. reputable conference talks or postmortems
4. high-quality public gameplay footage when primary material is insufficient

Record:

- exact product, platform, UI version or build when known
- observation date
- URLs or internal evidence identifiers
- which states were observed, not only the default screen
- source limitations and any inference

Use source status:

- `seed-observation`: high-level initial study; exact source set not yet pinned
- `source-verified`: sources and observed version are recorded
- `user-provided`: evidence was supplied by the user or team; note access restrictions

A public release should not mark a case `source-verified` without a reproducible source record.

## Required Case Sections

- `Why study it`
- `Transferable patterns`
- `Interaction details`
- `What not to copy`
- `Implementation checklist`
- `Verification notes`

A case should analyze at least three UI states or transitions. Avoid describing only a static composition.

## Acceptance Criteria for New Cases

A new case must add at least one pattern tag not already well covered, or materially deepen an existing pattern with a different input model or genre context.

Reject a case when:

- it is nearly identical to an existing case
- analysis is limited to “looks clean” or “uses good colors”
- only marketing screenshots are available
- the transferable pattern cannot be separated from proprietary art
- the case encourages inaccessible or input-incompatible behavior without explicit caveats
- no task eval demonstrates when Codex should select it

## Versioning

- Add cases in a minor release.
- Correct source or factual metadata in a patch release.
- Change the manifest schema only with a migration note and major or explicitly compatible minor version.
- Keep `added_in`, `reviewed_on`, and `source_status` per case.
- Retire stale cases by marking `status: archived`; do not silently delete context used by old evals.

## Copyright and Trade Dress

Store analysis and metadata by default. Do not bundle screenshots, extracted assets, proprietary fonts, logos, or music unless the repository owner has permission. Describe patterns in generic design language and generate new assets from the target project's own art direction.
