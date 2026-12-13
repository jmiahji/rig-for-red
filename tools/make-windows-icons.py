# Draws the Windows icons and installer art: the same red porthole as the Mac icon (tools/make-icon.swift).
# Usage: python3 tools/make-windows-icons.py windows/assets   (needs Pillow)
import io, os, struct, sys
from PIL import Image, ImageDraw, ImageFont, ImageOps

S = 1024  # drawing size; every output is downscaled from this


def disc_mask(size, cx, cy, r):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    return m


def porthole(img, cx, cy, R, on, rivets):
    ring = ImageOps.colorize(Image.linear_gradient("L").resize((S, S)), (72, 72, 78), (168, 168, 174))
    img.paste(ring, (0, 0), disc_mask(S, cx, cy, R))
    d = ImageDraw.Draw(img)
    if rivets:
        import math
        for i in range(8):
            a = i * math.pi / 4 + math.pi / 8
            x, y, rr = cx + math.cos(a) * R * 0.89, cy + math.sin(a) * R * 0.89, R * 0.045
            d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(209, 209, 209))
    g = R * (0.765 if rivets else 0.72)
    radial = Image.radial_gradient("L").point(lambda v: min(255, v * 2)).resize((int(2 * g), int(2 * g)))
    stops = [(255, 82, 61), (199, 10, 10), (77, 0, 5)] if on else [(78, 82, 96), (44, 46, 56), (20, 20, 26)]
    glass = ImageOps.colorize(radial, stops[0], stops[2], stops[1])
    img.paste(glass, (int(cx - g), int(cy - g)), disc_mask(int(2 * g), g, g, g))
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse((cx - g * 0.68, cy - g * 0.74, cx + g * 0.09, cy - g * 0.31), fill=(255, 255, 255, 46))
    img.alpha_composite(hl)


def app_icon():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bg = ImageOps.colorize(Image.linear_gradient("L").resize((S, S)), (26, 28, 41), (8, 8, 15)).convert("RGBA")
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).rounded_rectangle((24, 24, S - 24, S - 24), radius=190, fill=255)
    img.paste(bg, (0, 0), m)
    porthole(img, S / 2, S / 2, S * 0.37, on=True, rivets=True)
    return img


def tray_icon(on, size):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    porthole(img, S / 2, S / 2, S * 0.48, on=on, rivets=size >= 32)
    return img


def write_ico(path, images):
    # ICO with a PNG image per size (Windows Vista and later read these).
    entries, blobs, offset = [], [], 6 + 16 * len(images)
    for im in images:
        buf = io.BytesIO(); im.save(buf, "PNG"); data = buf.getvalue()
        w = im.width if im.width < 256 else 0
        entries.append(struct.pack("<BBBBHHII", w, w, 0, 0, 1, 32, len(data), offset))
        blobs.append(data); offset += len(data)
    with open(path, "wb") as f:
        f.write(struct.pack("<HHH", 0, 1, len(images)) + b"".join(entries) + b"".join(blobs))


def shrink(img, size):
    return img.resize((size, size), Image.LANCZOS)


def welcome_bitmap(icon):
    # Installer welcome/finish page art, 2x the 164x314 NSIS size; NSIS scales it to fit.
    w, h = 328, 628
    img = ImageOps.colorize(Image.linear_gradient("L").resize((w, h)), (26, 28, 41), (8, 8, 15)).convert("RGBA")
    img.alpha_composite(shrink(icon, 200), ((w - 200) // 2, 150))
    try:
        font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 40)
    except OSError:
        font = ImageFont.load_default()
    d = ImageDraw.Draw(img)
    for text, y, fill in (("Rig for Red", 390, (236, 236, 240)), ("CISU", 560, (150, 152, 162))):
        tw = d.textlength(text, font=font)
        d.text(((w - tw) / 2, y), text, font=font, fill=fill)
    return img.convert("RGB")


out = sys.argv[1]
os.makedirs(out, exist_ok=True)
app = app_icon()
write_ico(os.path.join(out, "app.ico"), [shrink(app, s) for s in (16, 20, 24, 32, 40, 48, 64, 128, 256)])
for name, on in (("tray-on.ico", True), ("tray-off.ico", False)):
    write_ico(os.path.join(out, name), [shrink(tray_icon(on, s), s) for s in (16, 20, 24, 32, 40, 48, 64)])
welcome_bitmap(app).save(os.path.join(out, "welcome.bmp"))
