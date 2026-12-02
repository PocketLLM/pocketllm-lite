"""Builds assets/branding from the rendered logo set in ./out."""
import os, shutil
from PIL import Image, ImageDraw

SRC = "out"
REPO = r"D:\projects\pocketllm-lite"
B = os.path.join(REPO, "assets", "branding")
for d in ("", "launcher", "splash", "favicon", "logo-2", "source"):
    os.makedirs(os.path.join(B, d), exist_ok=True)


def rgba(p):
    return Image.open(os.path.join(SRC, p)).convert("RGBA")


def save(im, *parts):
    im.save(os.path.join(B, *parts), optimize=True)


tile = rgba("pocketllm-mascot-tile-1024.png")
square = rgba("pocketllm-mascot-square-1024.png")
mark = rgba("pocketllm-mascot-mark-1024.png")
bg = rgba("pocketllm-mascot-bg-1024.png")
fg = rgba("pocketllm-mascot-fg-1024.png")

save(tile, "blorple-logo.png")
shutil.copy(os.path.join(SRC, "pocketllm-mascot-tile.svg"), os.path.join(B, "blorple-logo.svg"))
save(square.convert("RGB"), "blorple-icon-square.png")
save(mark.crop(mark.getbbox()), "blorple-mark.png")

# Android adaptive layers (108dp canvas; content inside the 66dp safe circle)
save(bg.convert("RGB"), "launcher", "adaptive-background.png")
save(fg, "launcher", "adaptive-foreground.png")

# Monochrome (Android 13 themed icons): mascot silhouette, eyes cut out.
cut = Image.open(os.path.join(B, "source", "mascot_cut.png")).convert("RGBA") if os.path.exists(os.path.join(B, "source", "mascot_cut.png")) else Image.open("mascot_cut.png").convert("RGBA")
px = cut.load()
mono = Image.new("RGBA", cut.size, (0, 0, 0, 0))
mp = mono.load()
for y in range(cut.height):
    for x in range(cut.width):
        r, g, b, a = px[x, y]
        eye = r > 225 and g > 225 and b > 225
        if a > 40 and not eye:
            mp[x, y] = (255, 255, 255, a)
# same geometry as the adaptive foreground: tile scale 1.24, then x0.66 about (512,530)
sc = 1.24 * 0.66
w, h = round(cut.width * sc), round(cut.height * sc)
tile_x = (1024 - cut.width * 1.24) / 2 - 4
tile_y = (1024 - cut.height * 1.24) / 2 + 20
x = round(512 + (tile_x - 512) * 0.66)
y = round(530 + (tile_y - 530) * 0.66)
monoc = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
monoc.alpha_composite(mono.resize((w, h), Image.LANCZOS), (x, y))
save(monoc, "launcher", "adaptive-monochrome.png")

# Native splash: mascot only. Android 12 needs the icon inside a 640px circle
# of a 960px canvas; the pre-12 splash image is drawn as-is.
m = mark.crop(mark.getbbox())
def fit(img, box):
    k = min(box / img.width, box / img.height)
    return img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
c12 = Image.new("RGBA", (960, 960), (0, 0, 0, 0))
s12 = fit(m, 470)
c12.alpha_composite(s12, ((960 - s12.width) // 2, (960 - s12.height) // 2))
save(c12, "splash", "blorple-splash-android12.png")
pre = fit(m, 512)
cp = Image.new("RGBA", (640, 640), (0, 0, 0, 0))
cp.alpha_composite(pre, ((640 - pre.width) // 2, (640 - pre.height) // 2))
save(cp, "splash", "blorple-splash.png")

# Favicons / PWA icons from the rounded tile
for s in (16, 32, 48, 180, 192, 512):
    save(tile.resize((s, s), Image.LANCZOS), "favicon", f"blorple-{s}.png")
tile.resize((48, 48), Image.LANCZOS).save(
    os.path.join(B, "favicon", "favicon.ico"), sizes=[(16, 16), (32, 32), (48, 48)])
# Maskable PWA icon: full-bleed square
for s in (192, 512):
    save(square.convert("RGB").resize((s, s), Image.LANCZOS), "favicon", f"blorple-maskable-{s}.png")

# Logo 2 (kept for later, not used yet)
for src, dst in (("pocketllm-sky-tile-1024.png", "blorple-logo-2.png"),
                 ("pocketllm-sky-square-1024.png", "blorple-logo-2-square.png"),
                 ("pocketllm-star-b-mark-1024.png", "blorple-star-b-mark.png")):
    save(rgba(src), "logo-2", dst)
for src, dst in (("pocketllm-sky-tile.svg", "blorple-logo-2.svg"),
                 ("pocketllm-star-b-mark.svg", "blorple-star-b-mark.svg")):
    shutil.copy(os.path.join(SRC, src), os.path.join(B, "logo-2", dst))

# Play Store listing icon
os.makedirs(os.path.join(REPO, "artifacts", "play-store"), exist_ok=True)
square.convert("RGB").resize((512, 512), Image.LANCZOS).save(
    os.path.join(REPO, "artifacts", "play-store", "blorple-icon-512.png"), optimize=True)
print("branding built")
