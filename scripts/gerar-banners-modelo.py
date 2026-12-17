#!/usr/bin/env python3
# ==============================================================================
# Banners no modelo novo da Banca (ticket #103, GOST §9.3):
#   1200x630, fundo TEMÁTICO do projeto + nome + tagline curta ({title} — {tagline}).
#   Proibido: badges de linguagem, URLs, listas de features, rodapés impressos.
# Uso: python3 scripts/gerar-banners-modelo.py [nome ...]   (sem args: todos)
# ==============================================================================
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

W, H = 1200, 630
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
OUT = Path(__file__).resolve().parent.parent / "site" / "assets" / "banners"


def font(path, size):
    return ImageFont.truetype(path, size)


def base(c1, c2):
    im = Image.new("RGB", (W, H), c1)
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)))
    return im, d


def title_block(d, name, tagline, fg, accent):
    # Zona segura central 4:3: texto entre x=180..1020
    f_name = font(BOLD, 118 if len(name) <= 10 else 92)
    tw = d.textlength(name, font=f_name)
    x = (W - tw) / 2
    d.text((x + 5, 403), name, font=f_name, fill=accent)
    d.text((x, 398), name, font=f_name, fill=fg)
    f_tag = font(REG, 37)
    tag = f"— {tagline}"
    tw2 = d.textlength(tag, font=f_tag)
    d.text(((W - tw2) / 2, 540), tag, font=f_tag, fill=fg)


# --- Cenas temáticas (só desenho, sem texto além de nome+tagline) ---------------

def scene_trama(d):
    pts = [(220, 120), (480, 70), (760, 130), (1010, 80), (350, 250), (650, 230), (900, 260), (540, 330), (820, 350)]
    for i, (x, y) in enumerate(pts):
        for j, (u, v) in enumerate(pts):
            if j > i and (i + j) % 3 == 0:
                d.line([(x, y), (u, v)], fill=(122, 110, 200), width=3)
    for x, y in pts:
        d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(255, 209, 102), outline=(255, 255, 255), width=3)


def scene_quati(d):
    d.rounded_rectangle([390, 60, 810, 300], radius=36, fill=(255, 255, 255))
    d.polygon([(520, 300), (470, 360), (620, 300)], fill=(255, 255, 255))
    d.text((600, 95), "?", font=font(BOLD, 150), fill=(230, 0, 80), anchor="ma")
    for i, x in enumerate((250, 880)):
        d.rounded_rectangle([x, 130, x + 90, 210], radius=14, outline=(255, 255, 255), width=5)


def scene_esporo(d):
    d.line([(90, 210), (330, 210), (390, 110), (470, 300), (540, 210), (820, 210), (880, 130), (950, 280), (1010, 210), (1120, 210)], fill=(80, 255, 170), width=8)
    for x in (300, 600, 900):
        d.ellipse([x - 55, 255, x + 55, 365], outline=(80, 255, 170), width=5)
        d.ellipse([x - 8, 302, x + 8, 318], fill=(255, 209, 102))


def scene_iranse(d):
    for i in range(4):
        x = 180 + i * 230
        d.rounded_rectangle([x, 120, x + 150, 220], radius=10, outline=(255, 255, 255), width=5)
        d.polygon([(x, 120), (x + 75, 185), (x + 150, 120)], outline=(255, 209, 102), width=5)
        if i < 3:
            d.line([(x + 155, 170), (x + 225, 170)], fill=(255, 209, 102), width=6)


def scene_fera(d):
    for y in range(70, 360, 48):
        d.line([(60, y), (1140, y)], fill=(150, 180, 220), width=2)
    d.line([(150, 40), (150, 370)], fill=(240, 120, 120), width=3)
    d.ellipse([760, 90, 960, 290], outline=(30, 30, 30), width=7)
    d.arc([760, 90, 960, 290], 20, 140, fill=(30, 30, 30), width=5)
    d.arc([760, 90, 960, 290], 200, 320, fill=(30, 30, 30), width=5)
    d.line([(140, 330), (420, 250), (700, 330)], fill=(30, 30, 30), width=5)


def scene_lirica(d):
    lines = [(300, 110, 900), (260, 180, 860), (330, 250, 930), (280, 320, 840)]
    for x, y, u in lines:
        d.line([(x, y), (u, y)], fill=(120, 90, 60), width=4)
        for k in range(3):
            cx = x + 90 + k * 190
            d.arc([cx, y - 26, cx + 80, y + 26], 180, 360, fill=(230, 0, 80), width=5)


def scene_joaju_lirica(d):
    scene_lirica(d)
    d.ellipse([120, 90, 190, 160], outline=(140, 200, 255), width=5)
    d.line([(155, 160), (155, 330)], fill=(140, 200, 255), width=5)


def scene_simbiotyka(d):
    for i, (x, y, s) in enumerate(((280, 120, 1.0), (470, 80, 0.7), (880, 110, 0.85))):
        d.ellipse([x, y + 90 * s, x + 62 * s, y + 130 * s], fill=(255, 209, 102))
        d.line([(x + 58 * s, y + 100 * s), (x + 58 * s, y)], fill=(255, 209, 102), width=int(7 * s))
        d.line([(x + 58 * s, y), (x + 120 * s, y + 22 * s)], fill=(255, 209, 102), width=int(7 * s))
    for i in range(3):
        y = 250 + i * 42
        d.line([(300, y), (900 - i * 120, y)], fill=(230, 220, 255), width=5)


def scene_gossnab(d):
    d.line([(80, 260), (1120, 260)], fill=(160, 175, 200), width=8)
    for i, x in enumerate((200, 480, 760)):
        d.rectangle([x, 140, x + 150, 260], outline=(255, 209, 102), width=6)
        d.line([(x, 200), (x + 150, 200)], fill=(255, 209, 102), width=4)
    d.polygon([(1030, 235), (1090, 260), (1030, 285)], fill=(80, 255, 170))


def scene_kombinat(d):
    for i in range(4):
        x, y = 200 + i * 200, 80 + i * 62
        d.rounded_rectangle([x, y, x + 170, y + 74], radius=12, outline=(120, 240, 220), width=5)
        if i < 3:
            d.line([(x + 85, y + 78), (x + 85, y + 118)], fill=(255, 209, 102), width=6)


def scene_lunokhod(d):
    d.ellipse([880, 60, 1010, 190], fill=(235, 235, 225))
    d.ellipse([920, 95, 950, 125], fill=(200, 200, 190))
    d.ellipse([960, 130, 985, 155], fill=(205, 205, 195))
    for i in range(5):
        x = 140 + i * 130
        d.arc([x, 250, x + 80, 330], 200, 340, fill=(180, 180, 180), width=5)
    d.rectangle([430, 150, 560, 230], outline=(255, 255, 255), width=6)
    d.line([(495, 150), (495, 95)], fill=(255, 255, 255), width=5)
    d.ellipse([487, 82, 503, 98], fill=(255, 209, 102))


def scene_gosplan(d):
    for x in range(180, 1060, 110):
        d.line([(x, 70), (x, 350)], fill=(190, 90, 80), width=3)
    for y in range(70, 360, 70):
        d.line([(180, y), (1020, y)], fill=(190, 90, 80), width=3)
    d.line([(180, 350), (1020, 120)], fill=(255, 209, 102), width=7)
    d.ellipse([990, 100, 1030, 140], fill=(255, 209, 102))


def scene_kollontai(d):
    for cx, cy, r in ((360, 190, 90), (560, 130, 60), (760, 200, 75)):
        for a in range(0, 360, 45):
            x = cx + r * math.cos(math.radians(a)); y = cy + r * math.sin(math.radians(a))
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=(200, 215, 235))
        d.ellipse([cx - r + 18, cy - r + 18, cx + r - 18, cy + r - 18], outline=(200, 215, 235), width=7)
        d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=(255, 209, 102))


def scene_lilya(d):
    cx, cy = 600, 200
    for a in range(0, 360, 60):
        x = cx + 95 * math.cos(math.radians(a)); y = cy + 80 * math.sin(math.radians(a))
        d.ellipse([x - 62, y - 40, x + 62, y + 40], fill=(216, 180, 254))
    d.ellipse([cx - 38, cy - 38, cx + 38, cy + 38], fill=(255, 209, 102))
    d.line([(cx, cy + 40), (cx, 360)], fill=(120, 220, 150), width=7)


SCENES = {
    "trama": ((24, 22, 54), (44, 40, 92), scene_trama, (255, 255, 255), (255, 209, 102), "trama", "a web com identidade própria"),
    "quati": ((230, 0, 80), (255, 120, 60), scene_quati, (255, 255, 255), (255, 238, 0), "quati", "quiz de sala de aula, offline"),
    "esporo": ((8, 26, 20), (10, 50, 36), scene_esporo, (230, 255, 244), (80, 255, 170), "esporo", "vigia que só alerta em concordância"),
    "iranse": ((46, 26, 8), (94, 52, 16), scene_iranse, (255, 244, 230), (255, 209, 102), "iransé", "mensageiro da inferência local"),
    "fera-do-futebol": ((247, 244, 232), (232, 228, 210), scene_fera, (25, 25, 25), (230, 0, 80), "fera do futebol", "plataforma em rabisco de caderno"),
    "lirica": ((250, 246, 236), (238, 228, 204), scene_lirica, (43, 32, 24), (230, 0, 80), "lírica", "métrica poética em português"),
    "joaju-lirica": ((18, 30, 56), (26, 48, 92), scene_joaju_lirica, (240, 246, 255), (140, 200, 255), "joaju-lírica", "o motor de escansão do joaju"),
    "simbiotyka": ((38, 16, 66), (66, 28, 110), scene_simbiotyka, (255, 255, 255), (255, 209, 102), "simbiotyka", "letras em sincronia com a música"),
    "gossnab": ((22, 28, 40), (38, 50, 70), scene_gossnab, (240, 245, 252), (255, 209, 102), "gossnab", "o estado das entregas da casa"),
    "kombinat": ((8, 42, 46), (12, 70, 74), scene_kombinat, (235, 255, 252), (120, 240, 220), "kombinat", "a entrega contínua do ecossistema"),
    "lunokhod": ((16, 16, 22), (34, 34, 44), scene_lunokhod, (245, 245, 245), (255, 209, 102), "lunokhod", "quem avalia as regras da norma"),
    "gosplan": ((250, 242, 228), (240, 226, 198), scene_gosplan, (60, 30, 26), (178, 44, 36), "gosplan", "a camada estratégica da norma"),
    "kollontai": ((30, 44, 64), (48, 68, 96), scene_kollontai, (240, 246, 255), (200, 215, 235), "kollontai", "o perfil tático da norma"),
    "lilya": ((44, 26, 66), (70, 44, 100), scene_lilya, (250, 244, 255), (216, 180, 254), "lilya", "o perfil operacional da norma"),
}


def main():
    names = sys.argv[1:] or list(SCENES)
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names:
        c1, c2, scene, fg, accent, display, tagline = SCENES[name]
        im, d = base(c1, c2)
        scene(d)
        title_block(d, display, tagline, fg, accent)
        path = OUT / f"{name}-banner.png"
        im.save(path, optimize=True)
        print(f"{path.name}: {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
