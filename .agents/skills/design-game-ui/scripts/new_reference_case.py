#!/usr/bin/env python3
"""Create a reference-case Markdown skeleton and register it in case-library.json."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
from pathlib import Path


def slugify(value: str) -> str:
    value = value.strip().lower()
    value = re.sub(r"[^a-z0-9]+", "-", value)
    return re.sub(r"-{2,}", "-", value).strip("-")


def render_case(title: str, source_status: str) -> str:
    return f"""# {title}\n\n> Study status: {source_status}. Pin the exact platform, version, observation date, and sources before treating detailed observations as verified.\n\n## Why study it\n\nDescribe the concrete UI problem this case teaches.\n\n## Transferable patterns\n\n- Extract neutral, reusable design and interaction patterns.\n- Explain the context in which each pattern works.\n- Include at least three states or transitions.\n\n## Interaction details\n\n- Record pointer, keyboard, gamepad, touch, focus, pressed, selected, loading, cancel, and transition behavior that is relevant.\n\n## What not to copy\n\nList proprietary art, typography, exact composition, branded motifs, and context-specific behavior that must not be cloned.\n\n## Implementation checklist\n\n- Convert observations into testable requirements.\n- Name the states and viewports to capture.\n- Add or update a task eval that should select this case.\n\n## Verification notes\n\n- Source status: `{source_status}`.\n- Observed version: not yet pinned.\n- Sources: add reproducible URLs or internal evidence identifiers.\n- Limitations: describe unobserved states and inference.\n"""


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--library", type=Path, required=True)
    parser.add_argument("--title", required=True)
    parser.add_argument("--product", required=True)
    parser.add_argument("--genre", action="append", required=True)
    parser.add_argument("--platform", action="append")
    parser.add_argument("--surface", action="append", required=True)
    parser.add_argument("--strength", action="append", required=True)
    parser.add_argument("--tag", action="append", required=True)
    parser.add_argument("--added-in", required=True)
    parser.add_argument("--source-status", choices=["seed-observation", "source-verified", "user-provided"], default="seed-observation")
    parser.add_argument("--id", dest="case_id")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    library_path = args.library.resolve()
    data = json.loads(library_path.read_text(encoding="utf-8"))
    case_id = args.case_id or slugify(args.title)
    if not case_id:
        raise SystemExit("Unable to create a valid case id")
    if any(case.get("id") == case_id for case in data.get("cases", [])):
        raise SystemExit(f"Case id already exists: {case_id}")

    rel = f"cases/{case_id}.md"
    case_path = library_path.parent / rel
    if case_path.exists():
        raise SystemExit(f"Case file already exists: {case_path}")

    today = dt.date.today().isoformat()
    record = {
        "id": case_id,
        "title": args.title,
        "product": args.product,
        "platforms": args.platform or ["unspecified"],
        "genre": args.genre,
        "surfaces": args.surface,
        "strengths": args.strength,
        "pattern_tags": args.tag,
        "file": rel,
        "added_in": args.added_in,
        "reviewed_on": today,
        "source_status": args.source_status,
        "observed_version": None,
        "sources": [],
        "status": "active",
    }

    if args.dry_run:
        print(json.dumps(record, ensure_ascii=False, indent=2))
        return 0

    case_path.parent.mkdir(parents=True, exist_ok=True)
    case_path.write_text(render_case(args.title, args.source_status), encoding="utf-8")
    data.setdefault("cases", []).append(record)
    data["cases"] = sorted(data["cases"], key=lambda item: item["id"])
    data["updated_on"] = today
    library_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Created {case_path}")
    print(f"Updated {library_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
