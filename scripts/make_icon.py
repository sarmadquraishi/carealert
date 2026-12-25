"""Create a simple CareAlert launcher icon for every Android mipmap size."""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "carealert" / "android" / "app" / "src" / "main" / "res"

SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}


def draw_icon(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size), (14, 107, 103, 255))
    draw = ImageDraw.Draw(image)
    margin = size * 0.12
    draw.rounded_rectangle(
        [margin, margin, size - margin, size - margin],
        radius=size * 0.18,
        fill=(246, 243, 238, 255),
    )
    # Medical cross
    cx, cy = size / 2, size / 2
    arm = size * 0.11
    length = size * 0.28
    draw.rectangle([cx - arm, cy - length, cx + arm, cy + length], fill=(14, 107, 103, 255))
    draw.rectangle([cx - length, cy - arm, cx + length, cy + arm], fill=(14, 107, 103, 255))
    # Small alert dot
    r = size * 0.08
    draw.ellipse(
        [size * 0.68, size * 0.18, size * 0.68 + 2 * r, size * 0.18 + 2 * r],
        fill=(224, 90, 79, 255),
    )
    return image


def main() -> None:
    for folder, size in SIZES.items():
        path = RES / folder / "ic_launcher.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        draw_icon(size).save(path)
        print(f"Wrote {path}")


if __name__ == "__main__":
    main()
