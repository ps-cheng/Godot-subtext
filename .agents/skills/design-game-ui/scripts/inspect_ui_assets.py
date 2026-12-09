#!/usr/bin/env python3
"""Inspect PNG and SVG UI assets against a JSON asset manifest."""

from __future__ import annotations

import argparse
import json
import struct
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def inspect_png(path: Path) -> dict[str, Any]:
    with path.open("rb") as handle:
        signature = handle.read(8)
        if signature != PNG_SIGNATURE:
            raise ValueError("invalid PNG signature")
        length = struct.unpack(">I", handle.read(4))[0]
        chunk_type = handle.read(4)
        if chunk_type != b"IHDR" or length != 13:
            raise ValueError("missing PNG IHDR")
        width, height, bit_depth, color_type, compression, filtering, interlace = struct.unpack(">IIBBBBB", handle.read(13))
    return {
        "format": "png",
        "width": width,
        "height": height,
        "bit_depth": bit_depth,
        "color_type": color_type,
        "has_alpha": color_type in {4, 6},
        "interlace": interlace,
    }


def parse_svg_length(value: str | None) -> float | None:
    if not value:
        return None
    cleaned = "".join(ch for ch in value if ch.isdigit() or ch in ".-")
    try:
        return float(cleaned)
    except ValueError:
        return None


def inspect_svg(path: Path) -> dict[str, Any]:
    root = ET.parse(path).getroot()
    tag = root.tag.rsplit("}", 1)[-1]
    if tag != "svg":
        raise ValueError("root element is not svg")
    view_box = root.attrib.get("viewBox")
    width = parse_svg_length(root.attrib.get("width"))
    height = parse_svg_length(root.attrib.get("height"))
    if view_box:
        parts = view_box.replace(",", " ").split()
        if len(parts) == 4:
            try:
                width = width or float(parts[2])
                height = height or float(parts[3])
            except ValueError:
                pass
    return {
        "format": "svg",
        "width": width,
        "height": height,
        "has_alpha": True,
        "viewBox": view_box,
    }


def inspect_file(path: Path) -> dict[str, Any]:
    suffix = path.suffix.lower()
    if suffix == ".png":
        result = inspect_png(path)
    elif suffix == ".svg":
        result = inspect_svg(path)
    else:
        raise ValueError(f"unsupported format {suffix}; expected PNG or SVG")
    result["bytes"] = path.stat().st_size
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--asset-root", type=Path, required=True)
    parser.add_argument("--allow-missing", action="store_true")
    parser.add_argument("--json", dest="json_output", type=Path)
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    assets = manifest.get("assets", [])
    if not isinstance(assets, list):
        raise SystemExit("Manifest assets must be an array")

    root = args.asset_root.resolve()
    findings: list[dict[str, Any]] = []
    results: list[dict[str, Any]] = []

    for asset in assets:
        asset_id = str(asset.get("id", "unknown"))
        output = asset.get("output")
        if not isinstance(output, str) or not output:
            findings.append({"severity": "error", "asset": asset_id, "message": "missing output path"})
            continue
        path = (root / output).resolve()
        try:
            path.relative_to(root)
        except ValueError:
            findings.append({"severity": "error", "asset": asset_id, "message": "output path escapes asset root"})
            continue
        if not path.is_file():
            severity = "warning" if args.allow_missing else "error"
            findings.append({"severity": severity, "asset": asset_id, "message": f"file not found: {output}"})
            continue
        try:
            info = inspect_file(path)
        except (OSError, ValueError, ET.ParseError) as exc:
            findings.append({"severity": "error", "asset": asset_id, "message": str(exc)})
            continue

        info.update({"id": asset_id, "path": output})
        results.append(info)
        expected = asset.get("generation_size")
        if info["format"] == "png" and isinstance(expected, dict):
            expected_width = expected.get("width")
            expected_height = expected.get("height")
            if expected_width and expected_height and (info["width"], info["height"]) != (expected_width, expected_height):
                findings.append({
                    "severity": "warning",
                    "asset": asset_id,
                    "message": f"pixel size {info['width']}x{info['height']} differs from manifest generation size {expected_width}x{expected_height}",
                })
        if asset.get("alpha_required") and not info.get("has_alpha"):
            findings.append({"severity": "error", "asset": asset_id, "message": "alpha channel required but not present"})
        max_bytes = asset.get("max_bytes")
        if isinstance(max_bytes, int) and info["bytes"] > max_bytes:
            findings.append({"severity": "warning", "asset": asset_id, "message": f"file is {info['bytes']} bytes; limit is {max_bytes}"})

    report = {"assets": results, "findings": findings}
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    for result in results:
        print(f"OK {result['id']}: {result['format']} {result.get('width')}x{result.get('height')} {result['bytes']} bytes")
    for finding in findings:
        print(f"{finding['severity'].upper()} {finding['asset']}: {finding['message']}")

    return 1 if any(item["severity"] == "error" for item in findings) else 0


if __name__ == "__main__":
    raise SystemExit(main())
