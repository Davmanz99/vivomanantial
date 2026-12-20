"""Draws the app's logo and writes every launcher icon from it.

    python tool/build_icons.py

Needs Pillow and Chrome (used headless to render the SVG). The church's seal
only ever existed here as a small photo with black corners, so it is redrawn
as vectors. Two versions come out of it:

  * assets/icon.png — the full seal, with the lettering around the ring.
  * the launcher icons — same ring, sun and cloud without the lettering,
    which is about 2 mm tall on a home screen and only reads as noise.
"""

import os
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
CHROME = os.environ.get(
    "CHROME", r"C:\Program Files\Google\Chrome\Application\chrome.exe"
)

YELLOW = "#f9d92f"
BLUE = "#76aae3"
INK = "#111111"

# Everything below is drawn around (0, 0); the picture inside the ring has a
# radius of 780.
CLOUD = (
    "M-560 400 C-625 400 -662 375 -662 335 C-662 290 -620 262 -552 266 "
    "C-575 180 -470 115 -365 115 C-335 115 -300 122 -274 136 "
    "C-290 40 -170 -44 -50 -44 C5 -44 55 -25 86 6 "
    "C112 -72 185 -122 278 -122 C395 -122 492 -35 492 80 "
    "C492 125 485 155 474 189 C492 176 515 170 542 170 "
    "C620 170 682 225 682 290 C682 350 620 400 540 400 Z"
)
# The sun rises from behind the cloud: nothing of it shows below its base.
HORIZON = '<clipPath id="sky"><rect x="-1200" y="-1200" width="2400" height="1490"/></clipPath>'
SUN = '<circle cx="240" cy="202" r="440" clip-path="url(#sky)"/>'
BEAMS = (
    '<path d="M-145 -43 L-1100 -478 L-700 -1120 L0 -176 L240 202 Z"/>'
    '<path d="M142 -228 L40 -1120 L640 -1120 L345 -218 L240 202 Z"/>'
)


def picture() -> str:
    return f"""
  {HORIZON}<clipPath id="disc"><circle r="780"/></clipPath>
  <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur stdDeviation="24"/></filter>
  <g clip-path="url(#disc)">
    <circle r="790" fill="{BLUE}"/>
    <g filter="url(#glow)">
      <circle cx="240" cy="202" r="462" fill="#fff" clip-path="url(#sky)"/></g>
    <g stroke="#fff" stroke-width="13">
      <path d="M430 -200 L800 -550 M530 -130 L900 -213"/>
      <g fill="{YELLOW}">{BEAMS}</g>
    </g>
    <g fill="{YELLOW}">{SUN}</g>
    <path d="{CLOUD}" fill="#fff"/>
  </g>
  <circle r="780" fill="none" stroke="{INK}" stroke-width="16"/>"""


def seal() -> str:
    """The full seal, ring lettering included; radius 1096."""
    text = (
        f'font-family="Century Schoolbook, Century" font-size="146" fill="{INK}"'
        ' text-anchor="middle"'
    )
    return f"""
  <circle r="1084" fill="{YELLOW}" stroke="#55534a" stroke-width="20"/>
  {picture()}
  <path id="low" d="M-954 0 A954 954 0 0 0 954 0" fill="none"/>
  <path id="top" d="M0 850 A850 850 0 0 1 0 -850 A850 850 0 0 1 0 850" fill="none"/>
  <text {text}>
    <textPath href="#top" startOffset="50%" textLength="2640">IGLESIA PENTECOSTAL NACIENTE</textPath></text>
  <text {text}>
    <textPath href="#low" startOffset="50%" textLength="2360">REVISTA MANANTIAL NACIENTE</textPath></text>"""


def badge() -> str:
    """Round icon on a transparent background; radius 980."""
    return (
        f'<circle r="968" fill="{YELLOW}" stroke="#d9b400" stroke-width="24"/>'
        + picture()
    )


def silhouette() -> str:
    """One colour, for Android's themed icons and the status bar."""
    return f"""
  <mask id="m"><rect x="-1000" y="-1000" width="2000" height="2000" fill="#fff"/>
    <path d="{CLOUD}" fill="#000" stroke="#000" stroke-width="90"/></mask>
  {HORIZON}<clipPath id="disc"><circle r="780"/></clipPath>
  <g clip-path="url(#disc)"><g mask="url(#m)" fill="#fff">{SUN}{BEAMS}
    <path d="M430 -200 L800 -550 M530 -130 L900 -213" stroke="#fff" stroke-width="50"/>
  </g></g>
  <path d="{CLOUD}" fill="#fff"/>"""


def render(body: str, half: float, background: str = "") -> Image.Image:
    """Renders [body] on a square reaching [half] units from the centre."""
    fill = (
        f'<rect x="{-half}" y="{-half}" width="100%" height="100%" fill="{background}"/>'
        if background
        else ""
    )
    svg = (
        "<!doctype html><body style='margin:0'>"
        "<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024'"
        f" style='display:block' viewBox='{-half} {-half} {2 * half} {2 * half}'>"
        f"{fill}{body}</svg>"
    )
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = Path(tmp, "i.html"), Path(tmp, "i.png")
        page.write_text(svg, encoding="utf-8")
        subprocess.run(
            [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
             f"--user-data-dir={tmp}/profile", "--window-size=1024,1024",
             "--force-device-scale-factor=2",
             "--default-background-color=00000000",
             f"--screenshot={shot}", page.as_uri()],
            check=True, capture_output=True,
        )  # fmt: skip
        return Image.open(shot).convert("RGBA")


def save(image: Image.Image, path: Path, size: int, opaque: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    out = image.resize((size, size), Image.LANCZOS)
    (out.convert("RGB") if opaque else out).save(path, optimize=True)


def main() -> None:
    save(render(seal(), 1110), ROOT / "assets/icon.png", 1024)

    round_icon = render(badge(), 990)
    # An adaptive icon is 108dp wide but launchers only show the middle 72dp,
    # so the black circle sits at 29dp and the yellow runs to the edges.
    dp = 788 / 29
    adaptive = render(picture(), 54 * dp)
    themed = render(silhouette(), 54 * dp)
    status_bar = render(silhouette(), 800)
    full_bleed = render(picture(), 36 * dp, YELLOW)

    scales = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, scale in scales.items():
        drawable = RES / f"drawable-{name}"
        save(round_icon, RES / f"mipmap-{name}/ic_launcher.png", int(48 * scale))
        save(adaptive, drawable / "ic_launcher_foreground.png", int(108 * scale))
        save(themed, drawable / "ic_launcher_monochrome.png", int(108 * scale))
        save(status_bar, drawable / "ic_notification.png", int(24 * scale))

    web = ROOT / "web"
    save(round_icon, web / "favicon.png", 48)
    for size in (192, 512):
        save(round_icon, web / f"icons/Icon-{size}.png", size)
        save(full_bleed, web / f"icons/Icon-maskable-{size}.png", size, opaque=True)

    round_icon.resize((256, 256), Image.LANCZOS).save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(s, s) for s in (16, 20, 24, 32, 40, 48, 64, 128, 256)],
    )

    # Apple: iOS rounds the corners itself and rejects transparency.
    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for path in ios.glob("*.png"):
        save(full_bleed, path, Image.open(path).width, opaque=True)
    mac = ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    for path in mac.glob("*.png"):
        save(round_icon, path, Image.open(path).width)


if __name__ == "__main__":
    main()
