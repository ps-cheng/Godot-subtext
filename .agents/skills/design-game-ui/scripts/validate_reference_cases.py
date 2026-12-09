#!/usr/bin/env python3
"""Validate the versioned game UI reference-case library."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
from pathlib import Path
from typing import Any

ID_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?$")
REQUIRED_HEADINGS = (
    "## Why study it",
    "## Transferable patterns",
    "## Interaction details",
    "## What not to copy",
    "## Implementation checklist",
    "## Verification notes",
)
REQUIRED_FIELDS = (
    "id",
    "title",
    "product",
    "platforms",
    "genre",
    "surfaces",
    "strengths",
    "pattern_tags",
    "file",
    "added_in",
    "reviewed_on",
    "source_status",
    "sources",
    "status",
)
SOURCE_STATUSES = {"seed-observation", "source-verified", "user-provided"}
CASE_STATUSES = {"active", "archived"}


def nonempty_list(value: Any) -> bool:
    return isinstance(value, list) and bool(value) and all(isinstance(item, str) and item.strip() for item in value)


def validate(library_path: Path) -> list[str]:
    errors: list[str] = []
    try:
        data = json.loads(library_path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return [f"Library not found: {library_path}"]
    except json.JSONDecodeError as exc:
        return [f"Invalid JSON: {exc}"]

    if data.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    if not SEMVER_RE.fullmatch(str(data.get("library_version", ""))):
        errors.append("library_version must be semantic version text")
    try:
        dt.date.fromisoformat(str(data.get("updated_on", "")))
    except ValueError:
        errors.append("updated_on must be an ISO date")

    cases = data.get("cases")
    if not isinstance(cases, list) or not cases:
        return errors + ["cases must be a non-empty array"]

    seen_ids: set[str] = set()
    seen_files: set[str] = set()
    root = library_path.parent.resolve()

    for index, case in enumerate(cases):
        prefix = f"case[{index}]"
        if not isinstance(case, dict):
            errors.append(f"{prefix} must be an object")
            continue
        missing = [field for field in REQUIRED_FIELDS if field not in case]
        if missing:
            errors.append(f"{prefix} missing fields: {', '.join(missing)}")
            continue

        case_id = str(case["id"])
        if not ID_RE.fullmatch(case_id):
            errors.append(f"{prefix}.id must be lowercase hyphen-case")
        if case_id in seen_ids:
            errors.append(f"Duplicate case id: {case_id}")
        seen_ids.add(case_id)

        for field in ("platforms", "genre", "surfaces", "strengths", "pattern_tags"):
            if not nonempty_list(case.get(field)):
                errors.append(f"{case_id}.{field} must be a non-empty string array")

        if not SEMVER_RE.fullmatch(str(case.get("added_in", ""))):
            errors.append(f"{case_id}.added_in must be semantic version text")
        try:
            dt.date.fromisoformat(str(case.get("reviewed_on", "")))
        except ValueError:
            errors.append(f"{case_id}.reviewed_on must be an ISO date")

        source_status = case.get("source_status")
        if source_status not in SOURCE_STATUSES:
            errors.append(f"{case_id}.source_status must be one of {sorted(SOURCE_STATUSES)}")
        sources = case.get("sources")
        if not isinstance(sources, list):
            errors.append(f"{case_id}.sources must be an array")
        elif source_status == "source-verified" and not sources:
            errors.append(f"{case_id} is source-verified but has no sources")
        elif any(not isinstance(source, str) or not source.strip() for source in sources):
            errors.append(f"{case_id}.sources entries must be non-empty strings")

        if case.get("status") not in CASE_STATUSES:
            errors.append(f"{case_id}.status must be active or archived")

        rel = str(case.get("file", ""))
        if rel in seen_files:
            errors.append(f"Duplicate case file: {rel}")
        seen_files.add(rel)
        file_path = (root / rel).resolve()
        try:
            file_path.relative_to(root)
        except ValueError:
            errors.append(f"{case_id}.file escapes the references directory")
            continue
        if not file_path.is_file():
            errors.append(f"{case_id} file not found: {rel}")
            continue
        text = file_path.read_text(encoding="utf-8")
        for heading in REQUIRED_HEADINGS:
            if heading not in text:
                errors.append(f"{case_id} missing heading: {heading}")
        if case_id.split("-")[0].lower() not in file_path.stem.lower() and case_id not in file_path.stem:
            errors.append(f"{case_id} file name does not clearly match the id")
        if re.search(r"!\[[^\]]*\]\((?!https?://)[^)]+\.(?:png|jpe?g|webp|gif)\)", text, re.IGNORECASE):
            errors.append(f"{case_id} bundles a local screenshot reference; keep public case studies text-only by default")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("library", type=Path, help="Path to case-library.json")
    args = parser.parse_args()
    errors = validate(args.library.resolve())
    if errors:
        print("Reference-case validation failed:")
        for error in errors:
            print(f"- {error}")
        return 1
    print("Reference-case validation passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
