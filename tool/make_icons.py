#!/usr/bin/env python3
"""آیکون ویندوز (چنداندازه)، آیکون لینوکس و اصلاح پنجره لینوکس"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
LOGO = ROOT / "assets" / "vexona.png"
RESAMPLE = getattr(Image, "Resampling", Image).LANCZOS
MARKER = "// VEXONA_ICON"

ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]

ICON_BLOCK = f"""  {MARKER}
  {{
    g_autofree gchar *exe_path = g_file_read_link("/proc/self/exe", NULL);
    if (exe_path != NULL) {{
      g_autofree gchar *exe_dir = g_path_get_dirname(exe_path);
      g_autofree gchar *icon_path = g_build_filename(
          exe_dir, "data", "flutter_assets", "assets", "vexona.png", NULL);
      gtk_window_set_icon_from_file(GTK_WINDOW(window), icon_path, NULL);
    }}
  }}
"""


def square_logo(size: int) -> Image.Image:
    src = Image.open(LOGO).convert("RGBA")
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    inner = max(1, int(size * 0.92))
    src.thumbnail((inner, inner), RESAMPLE)
    canvas.alpha_composite(
        src, ((size - src.width) // 2, (size - src.height) // 2)
    )
    return canvas


def windows_icon() -> None:
    out = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    out.parent.mkdir(parents=True, exist_ok=True)
    base = square_logo(256)
    frames = [base.resize((s, s), RESAMPLE) for s in ICO_SIZES]
    frames[-1].save(out, format="ICO", sizes=[(s, s) for s in ICO_SIZES])
    print(f"✓ windows icon: {out}")


def linux_icon() -> None:
    out = ROOT / "linux" / "runner" / "resources" / "app_icon.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    square_logo(256).save(out, "PNG")
    print(f"✓ linux icon: {out}")


def patch_linux_window() -> None:
    cc = ROOT / "linux" / "runner" / "my_application.cc"
    if not cc.is_file():
        print("– linux runner not found, skipped")
        return
    text = cc.read_text(encoding="utf-8")
    if MARKER in text:
        print("✓ linux window icon already patched")
        return
    lines = text.splitlines(keepends=True)
    for i, line in enumerate(lines):
        if "gtk_window_set_title(" in line:
            lines.insert(i + 1, ICON_BLOCK)
            cc.write_text("".join(lines), encoding="utf-8")
            print(f"✓ patched {cc}")
            return
    print("! gtk_window_set_title not found — patch skipped")


def main() -> None:
    if not LOGO.is_file():
        raise SystemExit(f"logo missing: {LOGO}")
    windows_icon()
    linux_icon()
    patch_linux_window()


if __name__ == "__main__":
    main()