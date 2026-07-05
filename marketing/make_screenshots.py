# Fabrique les captures App Store aux dimensions EXACTES exigées par Apple
# (1284x2778 px, iPhone 6,5"/6,7") à partir de captures iPhone brutes de
# n'importe quelle résolution.
#
# Usage :
#   1. Dépose tes captures dans marketing/screenshots_raw/ nommées par numéro :
#        1.png (ou 1.jpg) = écran Résultat / économie
#        2.png            = écran Scan
#        3.png            = écran Analyse
#        4.png            = Lettre de résiliation
#        5.png            = Accueil / tableau de bord
#      (tout autre fichier est traité sans bandeau, juste cadré)
#   2. python marketing/make_screenshots.py
#   3. Récupère marketing/screenshots_appstore/*.png -> glisser dans
#      App Store Connect (Aperçus et captures d'écran, iPhone 6,5").
#
# Mode brut (sans bandeau ni mise en scène, simple redimensionnement letterbox) :
#   python marketing/make_screenshots.py --plain
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import os
import sys

W, H = 1284, 2778  # taille EXACTE App Store iPhone 6,5"
BG = (11, 15, 20)          # #0B0F14
MINT = (52, 211, 153)      # #34D399
TEXT = (234, 241, 248)     # #EAF1F8
MUTED = (147, 161, 176)    # #93A1B0

ROOT = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(ROOT, "screenshots_raw")
OUT = os.path.join(ROOT, "screenshots_appstore")

# Bandeaux marketing (docs/10 §8) — la 1re et la 2e sont décisives.
CAPTIONS = {
    "1": ("Tu paies trop ?\nVois-le en 1 photo", "Ta facture comparée au prix du marché", "01_resultat"),
    "2": ("Scanne ta facture", "Une photo, c'est tout", "02_scan"),
    "3": ("L'IA lit tout pour toi", "Fournisseur, montant, offre, conso", "03_analyse"),
    "4": ("Change en 1 clic", "Lettre de résiliation prête à envoyer", "04_lettre"),
    "5": ("Tes économies,\nau même endroit", "Reprends le contrôle de tes dépenses", "05_accueil"),
}


def font(name, size):
    return ImageFont.truetype(rf"C:\Windows\Fonts\{name}", size)


def background():
    """Fond MyFakt : sombre + halos verts/cyan discrets (même langage que la landing)."""
    img = Image.new("RGB", (W, H), BG)
    glow = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(glow)
    d.ellipse([-500, -500, 700, 700], fill=(18, 60, 46))
    d.ellipse([800, H - 900, W + 500, H + 400], fill=(14, 48, 58))
    glow = glow.filter(ImageFilter.GaussianBlur(220))
    return Image.blend(img, glow, 0.8)


def rounded(img, radius):
    mask = Image.new("L", (img.width * 2, img.height * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, img.width * 2 - 1, img.height * 2 - 1], radius=radius * 2, fill=255)
    mask = mask.resize(img.size, Image.LANCZOS)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def draw_centered(d, y, text, f, fill, line_gap=1.12):
    for line in text.split("\n"):
        w = d.textlength(line, font=f)
        d.text(((W - w) / 2, y), line, font=f, fill=fill)
        y += int(f.size * line_gap)
    return y


def framed(shot, title, subtitle):
    """Capture mise en scène : bandeau texte + capture arrondie sur fond MyFakt."""
    img = background()
    d = ImageDraw.Draw(img)

    # Wordmark
    f_word = font("segoeuib.ttf", 56)
    w = d.textlength("MyFakt", font=f_word)
    d.text(((W - w - 18) / 2, 96), "MyFakt", font=f_word, fill=TEXT)
    d.text(((W - w - 18) / 2 + w + 4, 96), ".", font=f_word, fill=MINT)

    # Titre + sous-titre
    y = draw_centered(d, 210, title, font("segoeuib.ttf", 104), TEXT)
    y = draw_centered(d, y + 18, subtitle, font("segoeui.ttf", 52), MUTED)

    # Capture : occupe le reste, coins arrondis, liseré subtil
    top = y + 70
    avail_h = H - top + 220  # déborde volontairement en bas (effet « immersif »)
    scale = min((W - 200) / shot.width, avail_h / shot.height)
    sw, sh = int(shot.width * scale), int(shot.height * scale)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    shot = rounded(shot, radius=int(sw * 0.09))

    # ombre douce
    sh_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh_img).rounded_rectangle(
        [(W - sw) // 2 + 12, top + 26, (W + sw) // 2 + 12, top + sh + 26],
        radius=int(sw * 0.09), fill=(0, 0, 0, 150))
    sh_img = sh_img.filter(ImageFilter.GaussianBlur(30))
    img = Image.alpha_composite(img.convert("RGBA"), sh_img)

    img.paste(shot, ((W - sw) // 2, top), shot)

    # liseré
    d2 = ImageDraw.Draw(img)
    d2.rounded_rectangle(
        [(W - sw) // 2, top, (W + sw) // 2 - 1, top + sh - 1],
        radius=int(sw * 0.09), outline=(255, 255, 255, 46), width=3)
    return img.convert("RGB").crop((0, 0, W, H))


def plain(shot):
    """Letterbox simple : la capture entière, centrée sur fond sombre, taille exacte."""
    img = Image.new("RGB", (W, H), BG)
    scale = min(W / shot.width, H / shot.height)
    sw, sh = int(shot.width * scale), int(shot.height * scale)
    img.paste(shot.resize((sw, sh), Image.LANCZOS), ((W - sw) // 2, (H - sh) // 2))
    return img


def main():
    mode_plain = "--plain" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    if not os.path.isdir(RAW):
        os.makedirs(RAW)
        print(f"Dossier créé : {RAW}\nDépose tes captures iPhone dedans (1.png … 5.png) puis relance.")
        return

    files = sorted(f for f in os.listdir(RAW) if f.lower().endswith((".png", ".jpg", ".jpeg")))
    if not files:
        print(f"Aucune image dans {RAW} — dépose tes captures (1.png … 5.png) puis relance.")
        return

    for name in files:
        shot = Image.open(os.path.join(RAW, name)).convert("RGB")
        key = os.path.splitext(name)[0].lstrip("0")[:1]
        cap = CAPTIONS.get(key)
        if mode_plain or cap is None:
            out_img = plain(shot)
            out_name = f"{os.path.splitext(name)[0]}_6p5_plain.png"
        else:
            title, subtitle, slug = cap
            out_img = framed(shot, title, subtitle)
            out_name = f"{slug}_6p5.png"
        assert out_img.size == (W, H), f"taille inattendue {out_img.size}"
        out_img.save(os.path.join(OUT, out_name), optimize=True)
        print(f"{name} -> {out_name} ({W}x{H})")

    print(f"\nTerminé : {OUT}\nGlisse ces fichiers dans App Store Connect (iPhone 6,5\").")


if __name__ == "__main__":
    main()
