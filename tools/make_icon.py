"""Game icon: a gold casino chip with a pink neon rim and a "JB" monogram.
Writes icon.png (256 px, the project icon) and icon.ico (Windows exe). python3 tools/make_icon.py"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
FONTS = ROOT + "assets/ui/fonts/"
N = 1024
BG = (28, 14, 40)
PINK = (255, 60, 200)
GOLD = (242, 196, 92)
GOLD_D = (166, 116, 34)
RED = (150, 28, 48)
img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle((16, 16, N - 16, N - 16), radius=190, fill=BG + (255,))
# Neon ring glow.
glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse((90, 90, N - 90, N - 90), outline=PINK + (255,), width=46)
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(36)))
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(10)))
d = ImageDraw.Draw(img)
d.ellipse((104, 104, N - 104, N - 104), outline=(255, 190, 240, 255), width=14)
# The chip.
c = N / 2
R = 360
d.ellipse((c - R, c - R, c + R, c + R), fill=GOLD + (255,))
for i in range(8):
    a = i * math.pi / 4
    w = 0.16
    pts = [(c + R * math.cos(a + s), c + R * math.sin(a + s)) for s in (-w, w)]
    pts += [(c + (R - 70) * math.cos(a + w * 0.9), c + (R - 70) * math.sin(a + w * 0.9)),
            (c + (R - 70) * math.cos(a - w * 0.9), c + (R - 70) * math.sin(a - w * 0.9))]
    d.polygon([pts[0], pts[1], pts[2], pts[3]], fill=RED + (255,))
r2 = R - 92
d.ellipse((c - r2, c - r2, c + r2, c + r2), fill=(250, 214, 120, 255), outline=GOLD_D + (255,), width=12)
font = ImageFont.truetype(FONTS + "Lobster-Regular.ttf", 330)
d.text((c, c + 10), "JB", font=font, anchor="mm", fill=(60, 14, 50, 255))
img.resize((256, 256), Image.LANCZOS).save(ROOT + "icon.png")
sizes = [(s, s) for s in (16, 24, 32, 48, 64, 128, 256)]
img.save(ROOT + "icon.ico", sizes=sizes)
