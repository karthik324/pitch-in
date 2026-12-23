"""Frames raw emulator captures for the Play listing (1080x1920, 9:16).

    python3 tool/screenshots/frame.py

Reads docs/store/screenshots/raw/<n>-<screen>.png (1080x2400 captures from
tool/screenshots/main.dart) and writes docs/store/screenshots/<n>-<screen>.png
with a caption on brand blue. The status bar is cropped off. Needs Pillow.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "docs/store/screenshots"
FONT = ROOT / "assets/fonts/SpaceGrotesk-Bold.ttf"
BRAND = (29, 78, 216)

CAPTIONS = {
    "games": "Your next game\nat a glance",
    "game": "Who's in,\nwho's paid",
    "teams": "Fair teams\nin one tap",
    "players": "Private ratings,\nonly you see them",
    "group": "Set it up once",
}

W, H = 1080, 1920
STATUS_BAR = 84  # px cropped off the top of a 1080x2400 capture
SHOT_W = 800
RADIUS = 44

font = ImageFont.truetype(str(FONT), 76)

for raw in sorted((SHOTS / "raw").glob("*.png")):
    screen = raw.stem.split("-", 1)[1]
    shot = Image.open(raw).convert("RGB").crop((0, STATUS_BAR, 1080, 2400))
    shot = shot.resize((SHOT_W, round(shot.height * SHOT_W / shot.width)), Image.LANCZOS)

    canvas = Image.new("RGB", (W, H), BRAND)
    draw = ImageDraw.Draw(canvas)
    draw.multiline_text(
        (W // 2, 120), CAPTIONS[screen], font=font, fill="white",
        anchor="ma", align="center", spacing=14,
    )

    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, shot.width - 1, shot.height + RADIUS), radius=RADIUS, fill=255
    )
    top = 420
    canvas.paste(shot, ((W - SHOT_W) // 2, top), mask)  # runs off the bottom
    out = SHOTS / raw.name
    canvas.save(out, optimize=True)
    print(out.relative_to(ROOT))
