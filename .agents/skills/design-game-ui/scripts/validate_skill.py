#!/usr/bin/env python3
"""Validate the local design-game-ui skill without third-party dependencies."""

from __future__ import annotations

import re
import sys
from pathlib import Path

NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
PATH_REF_RE = re.compile(r"`((?:references|scripts|assets)/[A-Za-z0-9_./-]+)`")
ALLOWED_FRONTMATTER = {"name", "description"}


def parse_frontmatter(text: str) -> tuple[dict[str, str], str]:
    match = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n?", text, re.DOTALL)
    if not match:
        raise ValueError("SKILL.md must start with valid YAML frontmatter")

    block = match.group(1)
    result: dict[str, str] = {}
    lines = block.splitlines()
    index = 0
    while index < len(lines):
        line = lines[index]
        if not line.strip() or line.lstrip().startswith("#"):
            index += 1
            continue
        if line.startswith((" ", "\t")) or ":" not in line:
            raise ValueError(f"Unsupported frontmatter line: {line!r}")
        key, raw = line.split(":", 1)
        key = key.strip()
        raw = raw.strip()
        if raw in {">", "|"}:
            folded: list[str] = []
            index += 1
            while index < len(lines) and (lines[index].startswith(" ") or not lines[index].strip()):
                folded.append(lines[index].strip())
                index += 1
            value = (" " if raw == ">" else "\n").join(folded).strip()
            result[key] = value
            continue
        if len(raw) >= 2 and raw[0] == raw[-1] and raw[0] in {'"', "'"}:
            raw = raw[1:-1]
            raw = raw.replace(r'\"', '"').replace(r"\\", "\\")
        result[key] = raw
        index += 1
    return result, text[match.end():]


def parse_openai_yaml(path: Path) -> tuple[dict[str, str], dict[str, str]]:
    text = path.read_text(encoding="utf-8")
    interface: dict[str, str] = {}
    policy: dict[str, str] = {}
    section: str | None = None
    for raw_line in text.splitlines():
        line = raw_line.rstrip()
        if not line or line.lstrip().startswith("#"):
            continue
        if not line.startswith(" ") and line.endswith(":"):
            section = line[:-1].strip()
            continue
        match = re.match(r"^\s{2}([A-Za-z0-9_]+):\s*(.+?)\s*$", line)
        if not match or section not in {"interface", "policy"}:
            continue
        key, value = match.groups()
        if len(value) >= 2 and value[0] == value[-1] == '"':
            value = value[1:-1]
        (interface if section == "interface" else policy)[key] = value
    return interface, policy


def validate(skill_dir: Path) -> list[str]:
    errors: list[str] = []
    skill_dir = skill_dir.resolve()
    skill_md = skill_dir / "SKILL.md"
    if not skill_md.is_file():
        return ["SKILL.md not found"]

    text = skill_md.read_text(encoding="utf-8")
    try:
        frontmatter, body = parse_frontmatter(text)
    except ValueError as exc:
        return [str(exc)]

    unexpected = set(frontmatter) - ALLOWED_FRONTMATTER
    if unexpected:
        errors.append(f"Unexpected SKILL.md frontmatter keys: {', '.join(sorted(unexpected))}")

    name = frontmatter.get("name", "").strip()
    description = frontmatter.get("description", "").strip()
    if not name:
        errors.append("Missing frontmatter name")
    elif not NAME_RE.fullmatch(name):
        errors.append("Skill name must use lowercase letters, digits, and single hyphens")
    elif len(name) > 64:
        errors.append("Skill name exceeds 64 characters")
    elif skill_dir.name != name:
        errors.append(f"Folder name {skill_dir.name!r} does not match skill name {name!r}")

    if not description:
        errors.append("Missing frontmatter description")
    else:
        if len(description) > 1024:
            errors.append(f"Description exceeds 1024 characters ({len(description)})")
        if "<" in description or ">" in description:
            errors.append("Description must not contain angle brackets")
        for phrase in ("Use for", "Do not use"):
            if phrase not in description:
                errors.append(f"Description should include explicit scope phrase: {phrase!r}")

    line_count = len(text.splitlines())
    if line_count > 500:
        errors.append(f"SKILL.md has {line_count} lines; keep it at or below 500")
    if len(body.split()) < 100:
        errors.append("SKILL.md body appears too short to define a reliable workflow")

    for rel in sorted(set(PATH_REF_RE.findall(body))):
        candidate = skill_dir / rel
        if not candidate.exists():
            errors.append(f"Referenced resource does not exist: {rel}")

    metadata_path = skill_dir / "agents" / "openai.yaml"
    if not metadata_path.is_file():
        errors.append("agents/openai.yaml not found")
    else:
        interface, policy = parse_openai_yaml(metadata_path)
        for key in ("display_name", "short_description", "default_prompt"):
            if not interface.get(key):
                errors.append(f"agents/openai.yaml missing interface.{key}")
        short_description = interface.get("short_description", "")
        if short_description and not 25 <= len(short_description) <= 64:
            errors.append("interface.short_description must be 25-64 characters")
        implicit = policy.get("allow_implicit_invocation")
        if implicit not in {"true", "false"}:
            errors.append("policy.allow_implicit_invocation must be true or false")

    for forbidden in ("README.md", "CHANGELOG.md", "INSTALLATION_GUIDE.md", "QUICK_REFERENCE.md"):
        if (skill_dir / forbidden).exists():
            errors.append(f"Extraneous user documentation inside skill folder: {forbidden}")

    if not (skill_dir / "references" / "case-library.json").is_file():
        errors.append("references/case-library.json not found")

    return errors


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] in {"-h", "--help"}:
        print("Usage: python3 validate_skill.py /path/to/skill")
        return 0 if len(sys.argv) == 2 else 2
    errors = validate(Path(sys.argv[1]))
    if errors:
        print("Skill validation failed:")
        for error in errors:
            print(f"- {error}")
        return 1
    print("Skill validation passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
