"""Compose les visuels de la série de sortie : illustration GPT Image + textes MyFakt.

Usage : python3 compose.py  (lit raw/*.png, écrit out/*.png)
Instagram 1080x1350 (4:5) et TikTok 1080x1920 (9:16).
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).parent
ASSETS = ROOT.parents[2] / "app" / "assets"
FONT = str(ASSETS / "fonts" / "Sora.ttf")
GREEN = (25, 255, 140)
TEXT = (242, 255, 248)
MUTED = (157, 184, 172)
BG = (0, 3, 2)


def font(size, weight="Bold"):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_name(weight)
    except Exception:
        pass
    return f


def cover(img, w, h, anchor_y=0.6):
    s = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
    x = (img.width - w) // 2
    y = int((img.height - h) * anchor_y)
    return img.crop((x, y, x + w, y + h))


def top_fade(img, height):
    grad = Image.new("L", (1, height))
    for y in range(height):
        grad.putpixel((0, y), int(235 * (1 - y / height) ** 1.4))
    mask = grad.resize((img.width, height))
    shade = Image.new("RGB", (img.width, height), BG)
    img.paste(shade, (0, 0), mask)
    return img


def bottom_fade(img, height):
    grad = Image.new("L", (1, height))
    for y in range(height):
        grad.putpixel((0, y), int(225 * (y / height) ** 1.6))
    mask = grad.resize((img.width, height))
    shade = Image.new("RGB", (img.width, height), BG)
    img.paste(shade, (0, img.height - height), mask)
    return img


def wrap(draw, text, f, max_w):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if draw.textlength(t, font=f) <= max_w:
            cur = t
        else:
            lines.append(cur)
            cur = word
    lines.append(cur)
    return lines


def glow_text(img, xy, text, f, fill, anchor="ma"):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(xy, text, font=f, fill=fill + (150,), anchor=anchor)
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(14)))
    ImageDraw.Draw(img).text(xy, text, font=f, fill=fill, anchor=anchor)


def compose(raw, out, w, h, kicker, title, accent, subtitle, overlay=None, top_pad=None, verdict=None):
    base = cover(Image.open(raw).convert("RGB"), w, h, anchor_y=0.75 if h > 1400 else 0.7)
    base = top_fade(base, int(h * 0.55))
    base = bottom_fade(base, int(h * 0.22))
    img = base.convert("RGBA")
    if overlay:
        ov = Image.open(overlay).convert("RGBA")
        size = int(w * 0.56)
        ov = ov.resize((size, size), Image.LANCZOS)
        img.alpha_composite(ov, ((w - size) // 2, int(h * (0.50 if h > 1400 else 0.40))))
    d = ImageDraw.Draw(img)
    cx = w // 2
    y = top_pad or int(h * 0.075)
    if h > 1400:
        y += 90  # marge haute TikTok

    kf = font(30, "SemiBold")
    kw = d.textlength(kicker.upper(), font=kf) + 48
    pill = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(pill).rounded_rectangle((cx - kw / 2, y, cx + kw / 2, y + 56), radius=28,
                                           fill=(25, 255, 140, 34), outline=GREEN + (170,), width=2)
    img.alpha_composite(pill)
    d = ImageDraw.Draw(img)
    d.text((cx, y + 29), kicker.upper(), font=kf, fill=GREEN, anchor="mm")
    y += 92

    tf = font(86 if len(title) < 22 else 74, "ExtraBold")
    for line in wrap(d, title, tf, w - 140):
        d.text((cx, y), line, font=tf, fill=TEXT, anchor="ma")
        y += int(tf.size * 1.12)
    if verdict:
        y += 14
        vf = font(64, "ExtraBold")
        vw = d.textlength(verdict, font=vf) + 80
        badge = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(badge).rounded_rectangle((cx - vw / 2, y, cx + vw / 2, y + 96), radius=48, fill=(248, 113, 113, 255))
        img.alpha_composite(badge)
        d = ImageDraw.Draw(img)
        d.text((cx, y + 50), verdict, font=vf, fill=(20, 4, 4), anchor="mm")
        y += 114
    elif accent:
        af = font(86 if len(accent) < 22 else 74, "ExtraBold")
        for line in wrap(d, accent, af, w - 140):
            glow_text(img, (cx, y), line, af, GREEN)
            y += int(af.size * 1.12)
    d = ImageDraw.Draw(img)
    y += 18
    sf = font(40, "Medium")
    for line in wrap(d, subtitle, sf, w - 160):
        d.text((cx, y), line, font=sf, fill=(200, 222, 212), anchor="ma")
        y += 54

    # pied : logo + App Store
    logo = Image.open(ASSETS / "icon" / "app_icon.png").convert("RGBA").resize((64, 64), Image.LANCZOS)
    m = Image.new("L", (64, 64), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 63, 63), radius=15, fill=255)
    logo.putalpha(m)
    fy = h - (260 if h > 1400 else 120)
    ff = font(34, "Bold")
    label = "MyFakt  ·  Gratuit sur l'App Store"
    tw = d.textlength(label, font=ff)
    total = 64 + 20 + tw
    x0 = cx - total / 2
    img.alpha_composite(logo, (int(x0), fy))
    d.text((x0 + 84, fy + 32), label, font=ff, fill=TEXT, anchor="lm")
    img.convert("RGB").save(out, quality=95)


POSTS = [
    # id, image brute, kicker, titre, accent, sous-titre, overlay
    ("P1_sortie", "launch", "Nouveau", "MyFakt est", "sur l'App Store", "Une photo de ta facture. La réponse en 20 secondes.", None),
    ("P2_entrop", "coins", "La question", "Combien tu paies", "en trop ?", "Scanne ta facture : MyFakt la compare aux prix officiels.", None),
    ("P3_vraifaux", "bulb", "Vrai ou faux ?", "Changer de fournisseur coupe le courant", "FAUX", "Tu changes de fournisseur sans aucune coupure de courant.", None),
    ("P4_janvier", "tiles", "Avant janvier", "3 factures à", "vérifier", "Ta box, ton forfait mobile, ton assurance.", None),
    ("P5_gardien", "shield", "Premium", "Le gardien de", "tes factures", "On te prévient dès qu'une offre équivalente coûte moins cher.", None),
    ("P6_fakto", "stage", "Je te présente", "Fakto", "", "Il lit tes factures pour toi. Tu gardes l'argent.", ASSETS / "mascot" / "fakto_happy.png"),
    ("P7_donnees", "vault", "Et mes données ?", "Tes factures", "restent à toi", "Jamais vendues. Tu les supprimes quand tu veux.", None),
]

if __name__ == "__main__":
    for pid, raw, k, t, a, s, ov in POSTS:
        v = a if a == "FAUX" else None
        src = ROOT / "raw" / f"{raw}.png"
        if not src.exists():
            print("manque", src)
            continue
        compose(src, ROOT / "out" / f"{pid}_insta.png", 1080, 1350, k, t, a, s, ov, verdict=v)
        compose(src, ROOT / "out" / f"{pid}_tiktok.png", 1080, 1920, k, t, a, s, ov, verdict=v)
        print("ok", pid)
