"""Greyscale / squint evidence, never imported as production UI assets.

Run with isolated Python and Pillow:
  python -I tools/ui_surface_diagnostics.py tests/screenshots/surface_after
No contrast enhancement: these are the actual captured values.
"""
from pathlib import Path
import argparse
from PIL import Image, ImageDraw, ImageFilter, ImageOps


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    out = args.directory / "diagnostics"
    out.mkdir(exist_ok=True)
    for path in sorted(args.directory.glob("*.png")):
        with Image.open(path) as image:
            gray = ImageOps.grayscale(image).convert("RGB")
        gray.save(out / (path.stem + "_gray.png"))
        gray.filter(ImageFilter.GaussianBlur(5)).save(out / (path.stem + "_squint.png"))
    # One comparable sheet for each viewport, with grayscale beside blur.
    for size in ["1920x1080", "1280x720", "1024x720", "900x700", "520x760"]:
        source = out / ("polish_chat_" + size + "_gray.png")
        if not source.exists():
            source = out / ("chat_" + size + "_gray.png")
        if not source.exists():
            continue
        with Image.open(source) as image:
            gray = image.copy()
        gray.thumbnail((800, 760), Image.Resampling.LANCZOS)
        with Image.open(source.with_name(source.stem.replace("_gray", "_squint") + ".png")) as image:
            blur = image.resize(gray.size, Image.Resampling.LANCZOS)
        sheet = Image.new("RGB", (gray.width * 2, gray.height + 30), "#090b0e")
        sheet.paste(gray, (0, 30))
        sheet.paste(blur, (gray.width, 30))
        draw = ImageDraw.Draw(sheet)
        draw.text((8, 8), size + " / greyscale (no enhancement)", fill="white")
        draw.text((gray.width + 8, 8), "5px blur / squint", fill="white")
        sheet.save(out / ("check_" + size + ".png"))
    print(f"Wrote diagnostic images to {out}")


if __name__ == "__main__":
    main()
