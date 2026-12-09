#!/usr/bin/env python3
"""Build reproducible image-generation prompts from a direction lock and asset manifest."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any


def load_json(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise SystemExit(f"File not found: {path}") from exc
    except json.JSONDecodeError as exc:
        raise SystemExit(f"Invalid JSON in {path}: {exc}") from exc
    if not isinstance(value, dict):
        raise SystemExit(f"Expected a JSON object in {path}")
    return value


def text(value: Any, fallback: str = "unspecified") -> str:
    if isinstance(value, str) and value.strip():
        return value.strip()
    if isinstance(value, list) and value:
        return ", ".join(str(item) for item in value)
    return fallback


def safe_name(value: str) -> str:
    return re.sub(r"[^a-zA-Z0-9._-]+", "-", value).strip("-") or "asset"


def render_prompt(direction: dict[str, Any], manifest: dict[str, Any], asset: dict[str, Any]) -> str:
    context = direction.get("game_context", {})
    style = direction.get("direction", {})
    material = style.get("material_language", {})
    shape = style.get("shape_language", {})
    icon = style.get("icon_language", {})
    palette = style.get("palette", {})
    anchor = manifest.get("style_anchor", {})
    size = asset.get("generation_size", {})
    requirements = asset.get("requirements", [])
    states = asset.get("states", [])
    nine_slice = asset.get("nine_slice")

    lines = [
        "Create a production-ready game UI asset, not concept art and not a poster.",
        "",
        f"Asset ID: {text(asset.get('id'))}",
        f"Asset role: {text(asset.get('role'))}",
        f"Source type: {text(asset.get('source_type'))}",
        f"Final logical size: {text(asset.get('logical_size'))}",
        f"Generation canvas: {text(size.get('width'))} x {text(size.get('height'))} pixels",
        "",
        "Game and visual direction:",
        f"- Genre: {text(context.get('genre'))}",
        f"- Player fantasy: {text(context.get('game_fantasy'))}",
        f"- UI metaphor: {text(style.get('ui_metaphor'))}",
        f"- Primary material: {text(material.get('primary'))}",
        f"- Secondary material: {text(material.get('secondary'))}",
        f"- Surface behavior: {text(material.get('surface_behavior'))}",
        f"- Corner treatment: {text(shape.get('corners'))}",
        f"- Edge rhythm: {text(shape.get('edges'))}",
        f"- Silhouette language: {text(shape.get('silhouettes'))}",
        f"- Icon style: {text(icon.get('style'))}",
        f"- Icon optical weight: {text(icon.get('stroke_or_weight'))}",
        f"- Palette roles: {json.dumps(palette, ensure_ascii=False)}",
        "",
        "Production constraints:",
        f"- Transparent background required: {bool(asset.get('alpha_required'))}",
        f"- Transparent padding target: {text(asset.get('transparent_padding_percent'))}%",
        f"- Geometry locked across related states: {bool(asset.get('geometry_locked'))}",
        f"- Dynamic text remains outside the asset: {bool(asset.get('dynamic_text'))}",
        f"- State or family members: {text(states)}",
        "- Front-facing orthographic presentation unless the manifest explicitly requires world-space perspective.",
        "- No text, letters, numbers, logos, scenery, poster composition, uncontrolled cast shadow, or unrelated decoration.",
        "- Judge detail and silhouette at the final in-game size, not only at generation resolution.",
    ]
    if anchor.get("reference_path"):
        lines.append(f"- Match the approved style anchor when available: {anchor['reference_path']}")
    if nine_slice:
        lines.extend([
            f"- Nine-slice insets: top {nine_slice.get('top')}, right {nine_slice.get('right')}, bottom {nine_slice.get('bottom')}, left {nine_slice.get('left')}",
            "- Keep the stretchable center visually quiet and protect corner ornaments from deformation.",
        ])
    if requirements:
        lines.append("")
        lines.append("Asset-specific requirements:")
        lines.extend(f"- {item}" for item in requirements)
    lines.extend([
        "",
        "Output:",
        "- Return only the isolated production asset or requested family sheet.",
        f"- Intended output path: {text(asset.get('output'))}",
    ])
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--direction", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()

    direction = load_json(args.direction.resolve())
    manifest = load_json(args.manifest.resolve())
    assets = manifest.get("assets")
    if not isinstance(assets, list) or not assets:
        raise SystemExit("Manifest assets must be a non-empty array")

    out_dir = args.out.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    generated: list[dict[str, str]] = []
    for asset in assets:
        if not isinstance(asset, dict) or not asset.get("id"):
            raise SystemExit("Every asset must be an object with an id")
        filename = safe_name(str(asset["id"])) + ".txt"
        path = out_dir / filename
        path.write_text(render_prompt(direction, manifest, asset), encoding="utf-8")
        generated.append({"id": str(asset["id"]), "prompt_file": filename, "output": str(asset.get("output", ""))})
        print(f"Wrote {path}")

    summary = {
        "schema_version": 1,
        "direction": str(args.direction),
        "manifest": str(args.manifest),
        "prompts": generated,
    }
    (out_dir / "prompt-index.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
