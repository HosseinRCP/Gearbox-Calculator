"""ساخت تصویر اسپلش: لوگوی VEXONA + نوشته Made by VEXONA (روشن و تاریک)"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
LOGO = ASSETS / "vexona.png"
TEXT = "Made by VEXONA"

FONT_CANDIDATES = [
    ASSETS / "fonts" / "Shabnam.ttf",
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    Path("C:/Windows/Fonts/segoeuib.ttf"),
]

RESAMPLE = getattr(Image, "Resampling", Image).LANCZOS


def load_font(size: int) -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        if path.is_file():
            try:
                return ImageFont.truetype(str(path), size)
            except OSError:
                continue
    raise SystemExit("هیچ فونت TTF پیدا نشد؛ assets/fonts/Shabnam.ttf را قرار بده.")


def build(canvas_size: int, text_color, out_name: str) -> None:
    if not LOGO.is_file():
        raise SystemExit(f"لوگو پیدا نشد: {LOGO}")

    logo_size = int(canvas_size * 0.375)
    gap = int(canvas_size * 0.033)
    font_size = int(canvas_size * 0.053)

    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))

    logo = Image.open(LOGO).convert("RGBA")
    logo.thumbnail((logo_size, logo_size), RESAMPLE)

    font = load_font(font_size)
    probe = ImageDraw.Draw(canvas)
    bbox = probe.textbbox((0, 0), TEXT, font=font)
    text_h = bbox[3] - bbox[1]

    logo_top = (canvas_size - logo.height - gap - text_h) // 2
    logo_left = (canvas_size - logo.width) // 2
    canvas.alpha_composite(logo, (logo_left, logo_top))

    draw = ImageDraw.Draw(canvas)
    text_cy = logo_top + logo.height + gap + text_h / 2
    draw.text(
        (canvas_size / 2, text_cy),
        TEXT,
        font=font,
        fill=text_color,
        anchor="mm",
    )

    out = ASSETS / out_name
    canvas.save(out, "PNG")
    print(f"ساخته شد: {out}  ({canvas_size}×{canvas_size})")


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    light_text = (15, 23, 42, 255)
    dark_text = (226, 232, 240, 255)

    build(640, light_text, "splash_light.png")
    build(640, dark_text, "splash_dark.png")
    build(1152, light_text, "splash12_light.png")
    build(1152, dark_text, "splash12_dark.png")


if __name__ == "__main__":
    main()