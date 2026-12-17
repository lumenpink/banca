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

# --- Cenas temáticas: lote dos verbetes originais (#104 piloto + #111 lote) ---

def scene_cartoes(d):
    for i, (x, y) in enumerate(((330, 70), (450, 50), (570, 70))):
        d.rounded_rectangle([x, y, x + 240, y + 300], radius=16, outline=(255, 255, 255), width=5)
    d.ellipse([640, 130, 720, 230], outline=(255, 120, 140), width=7)
    d.line([(680, 160), (680, 300)], fill=(255, 120, 140), width=5)
    for k in range(3):
        d.line([(370, 130 + k * 55), (560, 130 + k * 55)], fill=(200, 210, 235), width=5)


def scene_resenha(d):
    d.rectangle([330, 50, 870, 350], outline=(245, 240, 225), width=5)
    for k in range(6):
        wdt = 460 if k % 2 == 0 else 380
        d.line([(380, 105 + k * 42), (380 + wdt, 105 + k * 42)], fill=(210, 205, 190), width=6)
    d.line([(380, 105), (840, 105)], fill=(255, 209, 102), width=8)
    d.ellipse([905, 235, 1005, 335], outline=(255, 209, 102), width=7)
    d.line([(985, 315), (1065, 375)], fill=(255, 209, 102), width=9)


def scene_pult(d):
    d.rounded_rectangle([170, 55, 1030, 345], radius=14, outline=(140, 240, 200), width=5)
    d.line([(170, 105), (1030, 105)], fill=(140, 240, 200), width=4)
    nodes = [(300, 165), (480, 165), (660, 165), (390, 265), (570, 265), (760, 265)]
    for x, y in nodes[1:3]:
        d.line([(390, 215), (x, 165)], fill=(140, 240, 200), width=3)
    for x, y in nodes[3:]:
        d.line([(480, 215), (x, 265)], fill=(140, 240, 200), width=3)
    for x, y in nodes:
        d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=(255, 209, 102))


def scene_fuxico(d):
    pts = [(250, 120), (520, 70), (800, 130), (420, 260), (700, 270), (950, 240)]
    for i, (x, y) in enumerate(pts):
        for j, (u, v) in enumerate(pts):
            if j > i and (i * 7 + j) % 3 == 0:
                d.line([(x, y), (u, v)], fill=(255, 160, 190), width=3)
    for x, y in pts:
        d.ellipse([x - 20, y - 20, x + 20, y + 20], outline=(255, 255, 255), width=5)
    d.polygon([(600, 300), (565, 350), (635, 350)], fill=(255, 209, 102))
    d.line([(600, 250), (600, 345)], fill=(255, 209, 102), width=9)


def scene_guara(d):
    d.ellipse([215, 190, 395, 370], outline=(245, 245, 245), width=13)
    d.ellipse([745, 190, 925, 370], outline=(245, 245, 245), width=13)
    d.line([(305, 280), (480, 150), (700, 165), (835, 280)], fill=(255, 140, 60), width=13)
    d.line([(480, 150), (560, 280), (305, 280)], fill=(255, 140, 60), width=11)
    d.line([(700, 165), (640, 280), (835, 280)], fill=(255, 140, 60), width=11)
    d.rounded_rectangle([455, 120, 640, 168], radius=22, fill=(255, 209, 102))
    d.line([(640, 140), (760, 118)], fill=(230, 230, 230), width=10)


def scene_indieinabox(d):
    d.polygon([(600, 60), (870, 150), (600, 240), (330, 150)], outline=(255, 255, 255), width=6)
    d.line([(330, 150), (330, 330), (600, 420), (600, 240)], fill=(255, 255, 255), width=5)
    d.line([(870, 150), (870, 330), (600, 420)], fill=(255, 255, 255), width=5)
    for x, y, r in ((600, 150, 26), (455, 235, 18), (745, 235, 18)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 209, 102))


def scene_hendu(d):
    d.rounded_rectangle([210, 70, 620, 210], radius=26, fill=(37, 211, 102))
    d.polygon([(300, 210), (270, 280), (390, 210)], fill=(37, 211, 102))
    for i in range(7):
        hgt = (28, 60, 95, 130, 95, 60, 28)[i]
        x = 285 + i * 42
        d.rounded_rectangle([x, 140 - hgt // 2, x + 20, 140 + hgt // 2], radius=9, fill=(10, 40, 25))
    d.rounded_rectangle([640, 190, 1010, 320], radius=26, outline=(255, 255, 255), width=5)
    d.ellipse([700, 225, 770, 295], outline=(255, 209, 102), width=6)
    d.line([(735, 210), (735, 310)], fill=(255, 209, 102), width=5)


def scene_ishcondidim(d):
    d.rectangle([300, 90, 900, 330], outline=(240, 240, 250), width=6)
    d.line([(300, 90), (600, 250), (900, 90)], fill=(240, 240, 250), width=5)
    d.rounded_rectangle([520, 190, 680, 330], radius=14, fill=(255, 209, 102))
    d.arc([545, 120, 655, 240], 180, 360, fill=(255, 209, 102), width=13)
    d.ellipse([578, 240, 622, 284], fill=(30, 30, 50))
    d.rectangle([592, 272, 608, 305], fill=(30, 30, 50))


def scene_kokorosim(d):
    pts = [(90, 210), (330, 210), (395, 120), (470, 300), (545, 210), (700, 210), (760, 155), (820, 265), (880, 210), (1110, 210)]
    d.line(pts, fill=(255, 90, 120), width=9)
    d.arc([470, 60, 730, 300], 200, 520, fill=(255, 255, 255), width=7)
    d.arc([470, 60, 730, 300], 20, 340, fill=(255, 255, 255), width=7)


def scene_lacraia(d):
    for i, x in enumerate((215, 480, 745)):
        d.rectangle([x, 80, x + 235, 340], outline=(255, 255, 255), width=6)
        for cy, r in ((150, 42), (265, 58)):
            d.ellipse([x + 117 - r, cy - r, x + 117 + r, cy + r], outline=(255, 209, 102), width=7)
            d.ellipse([x + 107, cy - 10, x + 127, cy + 10], fill=(255, 120, 60))
    for r in (60, 95, 130):
        d.arc([1080 - r, 210 - r, 1080 + r, 210 + r], 300, 60, fill=(120, 240, 220), width=5)


def scene_papeli(d):
    d.rectangle([320, 45, 880, 360], fill=(252, 250, 244))
    for k in range(5):
        d.line([(375, 105 + k * 42), (800 - (k % 3) * 60, 105 + k * 42)], fill=(150, 140, 125), width=5)
    d.line([(375, 84), (560, 84)], fill=(178, 44, 36), width=6)
    d.ellipse([790, 270, 870, 350], fill=(178, 44, 36))
    d.ellipse([812, 292, 848, 328], outline=(252, 250, 244), width=4)


def scene_paranorm(d):
    cx, cy = 600, 200
    pts = [(cx + 150 * math.cos(math.radians(a - 90)), cy + 150 * math.sin(math.radians(a - 90))) for a in range(0, 360, 72)]
    d.polygon(pts, outline=(200, 160, 255), width=7)
    d.ellipse([cx - 55, cy - 38, cx + 55, cy + 38], outline=(255, 209, 102), width=6)
    d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=(255, 209, 102))
    for a in range(0, 360, 45):
        x = cx + 195 * math.cos(math.radians(a)); y = cy + 195 * math.sin(math.radians(a))
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(200, 160, 255))


def scene_whostyles(d):
    d.text((330, 60), "Aa", font=font(BOLD, 230), fill=(255, 255, 255))
    for i, c in enumerate(((230, 0, 80), (255, 209, 102), (0, 190, 220), (120, 220, 150))):
        d.rectangle([700 + i * 62, 240, 752 + i * 62, 320], fill=c)
    d.line([(300, 320), (950, 320)], fill=(255, 255, 255), width=4)


def scene_whostyles_wp(d):
    d.ellipse([380, 55, 640, 315], outline=(255, 255, 255), width=7)
    d.text((455, 95), "W", font=font(BOLD, 170), fill=(255, 255, 255))
    d.text((680, 90), "Aa", font=font(BOLD, 130), fill=(255, 209, 102))
    for i, c in enumerate(((230, 0, 80), (0, 190, 220), (120, 220, 150))):
        d.rectangle([690 + i * 62, 250, 742 + i * 62, 320], fill=c)


def scene_zotero(d):
    for i, (c, wdt) in enumerate((((178, 44, 36), 300), ((230, 130, 40), 260), ((40, 110, 160), 285))):
        y = 275 - i * 78
        d.rounded_rectangle([330, y, 330 + wdt, y + 62], radius=8, fill=c)
    d.rectangle([760, 60, 950, 330], outline=(255, 255, 255), width=5)
    for k in range(4):
        d.line([(790, 115 + k * 48), (920, 115 + k * 48)], fill=(220, 220, 220), width=5)
    d.polygon([(950, 60), (950, 150), (905, 118), (860, 150), (860, 60)], fill=(255, 209, 102))
    d.line([(640, 190), (745, 190)], fill=(255, 209, 102), width=7)
    d.polygon([(745, 175), (770, 190), (745, 205)], fill=(255, 209, 102))


def scene_kvant(d):
    for k, wdt in enumerate((620, 480, 660, 350)):
        y = 95 + k * 62
        d.line([(240, y), (240 + wdt, y)], fill=(190, 230, 200), width=7)
    d.rectangle([905, 78, 955, 128], fill=(255, 209, 102))
    d.line([(200, 340), (990, 340)], fill=(120, 160, 130), width=3)


def scene_gost(d):
    d.rectangle([300, 55, 900, 350], outline=(255, 255, 255), width=5)
    for k in range(4):
        y = 110 + k * 55
        d.line([(350, y), (760, y)], fill=(200, 215, 235), width=6)
        d.line([(795, y - 8), (815, y + 6), (845, y - 16)], fill=(120, 240, 170), width=7)
    d.line([(300, 380), (900, 380)], fill=(255, 209, 102), width=4)
    for x in range(320, 900, 58):
        d.line([(x, 380), (x, 398)], fill=(255, 209, 102), width=4)


def scene_svyaz(d):
    for x in (170, 800):
        d.rounded_rectangle([x, 110, x + 230, 270], radius=12, outline=(255, 255, 255), width=6)
        d.line([(x + 25, 160), (x + 150, 160)], fill=(140, 220, 255), width=6)
        d.line([(x + 25, 205), (x + 110, 205)], fill=(140, 220, 255), width=6)
    d.line([(430, 150), (770, 150)], fill=(255, 209, 102), width=8)
    d.polygon([(770, 135), (800, 150), (770, 165)], fill=(255, 209, 102))
    d.line([(770, 235), (430, 235)], fill=(120, 240, 170), width=8)
    d.polygon([(430, 220), (400, 235), (430, 250)], fill=(120, 240, 170))


def scene_mayak(d):
    for a in (-28, 0, 28):
        x2 = 600 + 430 * math.cos(math.radians(a)); y2 = 150 + 430 * math.sin(math.radians(a))
        d.polygon([(600, 150), (x2, y2 - 42), (x2, y2 + 42)], fill=(120, 100, 30))
    d.polygon([(545, 330), (655, 330), (630, 170), (570, 170)], fill=(235, 235, 240))
    d.polygon([(570, 235), (637, 235), (630, 170), (577, 170)], fill=(200, 50, 60))
    d.rectangle([548, 120, 652, 172], fill=(40, 40, 50))
    d.ellipse([578, 128, 622, 164], fill=(255, 238, 0))
    d.line([(150, 345), (1050, 345)], fill=(90, 160, 220), width=6)
    d.arc([180, 320, 330, 380], 0, 180, fill=(90, 160, 220), width=5)
    d.arc([820, 320, 970, 380], 0, 180, fill=(90, 160, 220), width=5)


def scene_banca(d):
    for i in range(6):
        x = 180 + i * 140
        d.polygon([(x, 90), (x + 140, 90), (x + 118, 150), (x + 22, 150)], fill=(230, 0, 80) if i % 2 == 0 else (252, 250, 244))
    d.rectangle([180, 150, 1020, 165], fill=(30, 30, 30))
    for i, c in enumerate(((255, 209, 102), (0, 190, 220), (230, 0, 80), (120, 220, 150), (200, 160, 255))):
        x = 250 + i * 145
        d.rectangle([x, 200, x + 95, 330], fill=c)
        d.line([(x + 14, 235), (x + 80, 235)], fill=(30, 30, 30), width=5)
        d.line([(x + 14, 265), (x + 66, 265)], fill=(30, 30, 30), width=5)


def scene_joaju(d):
    d.rectangle([190, 70, 520, 330], outline=(255, 255, 255), width=5)
    for k in range(4):
        d.line([(225, 120 + k * 50), (470, 120 + k * 50)], fill=(210, 220, 240), width=6)
    d.line([(545, 200), (660, 200)], fill=(255, 209, 102), width=8)
    d.polygon([(660, 185), (688, 200), (660, 215)], fill=(255, 209, 102))
    pts = [(790, 110), (950, 90), (880, 210), (760, 280), (960, 300)]
    for i, (x, y) in enumerate(pts):
        for j, (u, v) in enumerate(pts):
            if j > i and (i + j) % 2 == 0:
                d.line([(x, y), (u, v)], fill=(140, 200, 255), width=3)
    for x, y in pts:
        d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(255, 120, 160))


def scene_joaju_obsidian(d):
    d.polygon([(600, 45), (760, 130), (715, 330), (485, 330), (440, 130)], fill=(26, 24, 34))
    d.polygon([(600, 45), (760, 130), (715, 330), (485, 330), (440, 130)], outline=(170, 150, 230), width=6)
    d.line([(600, 45), (600, 330)], fill=(120, 100, 180), width=4)
    d.line([(440, 130), (760, 130)], fill=(120, 100, 180), width=4)
    d.line([(520, 220), (680, 220)], fill=(200, 180, 255), width=5)


def scene_joaju_pedigree(d):
    def sq(x, y):
        d.rectangle([x - 26, y - 26, x + 26, y + 26], outline=(255, 255, 255), width=6)
    def ci(x, y):
        d.ellipse([x - 26, y - 26, x + 26, y + 26], outline=(255, 180, 200), width=6)
    sq(480, 110); ci(720, 110)
    d.line([(506, 110), (694, 110)], fill=(255, 255, 255), width=5)
    d.line([(600, 110), (600, 185)], fill=(255, 255, 255), width=5)
    d.line([(380, 185), (820, 185)], fill=(255, 255, 255), width=5)
    for x in (380, 600, 820):
        d.line([(x, 185), (x, 225)], fill=(255, 255, 255), width=5)
    sq(380, 255); ci(600, 255); sq(820, 255)
    d.line([(354, 255), (300, 320)], fill=(255, 209, 102), width=5)
    d.line([(846, 255), (900, 320)], fill=(255, 209, 102), width=5)


def scene_joaju_table(d):
    d.rectangle([230, 70, 970, 330], outline=(255, 255, 255), width=6)
    for y in (140, 210, 280):
        d.line([(230, y), (970, y)], fill=(255, 255, 255), width=4)
    for x in (480, 720):
        d.line([(x, 70), (x, 330)], fill=(255, 255, 255), width=4)
    d.rectangle([230, 70, 970, 140], fill=(178, 44, 36))
    for cell in ((300, 235), (550, 165), (790, 305)):
        x, y = cell
        d.line([(x, y), (x + 110, y)], fill=(255, 209, 102), width=6)


def scene_joaju_csv(d):
    d.rectangle([230, 70, 970, 330], outline=(220, 235, 255), width=5)
    for y in (135, 200, 265):
        d.line([(230, y), (970, y)], fill=(150, 180, 220), width=3)
    for x in (415, 600, 785):
        d.line([(x, 70), (x, 330)], fill=(150, 180, 220), width=3)
    f = font(BOLD, 64)
    for x, y in ((330, 160), (515, 225), (700, 95), (885, 290)):
        d.text((x, y), ",", font=f, fill=(255, 209, 102))


def scene_joaju_unfurl(d):
    d.rounded_rectangle([300, 60, 900, 340], radius=18, outline=(255, 255, 255), width=6)
    d.rectangle([330, 90, 560, 240], fill=(0, 150, 190))
    d.polygon([(360, 215), (450, 140), (505, 190), (535, 165), (560, 190), (560, 240), (360, 240)], fill=(255, 209, 102))
    d.ellipse([500, 110, 535, 145], fill=(255, 238, 0))
    for k in range(3):
        d.line([(600, 120 + k * 48), (860 - k * 50, 120 + k * 48)], fill=(220, 230, 245), width=6)
    d.line([(600, 285), (760, 285)], fill=(255, 120, 160), width=6)


def scene_joaju_web(d):
    d.rounded_rectangle([230, 60, 970, 340], radius=16, outline=(255, 255, 255), width=6)
    d.line([(230, 115), (970, 115)], fill=(255, 255, 255), width=4)
    for i, c in enumerate(((230, 80, 100), (255, 209, 102), (120, 240, 170))):
        d.ellipse([262 + i * 42, 76, 288 + i * 42, 102], fill=c)
    d.polygon([(555, 175), (555, 285), (665, 230)], fill=(255, 209, 102))
    for k in range(2):
        d.line([(300, 165 + k * 55), (480, 165 + k * 55)], fill=(190, 210, 240), width=6)
        d.line([(730, 165 + k * 55), (905, 165 + k * 55)], fill=(190, 210, 240), width=6)


def scene_lauda(d):
    d.rectangle([230, 85, 970, 335], outline=(255, 255, 255), width=7)
    d.line([(230, 85), (600, 265), (970, 85)], fill=(255, 255, 255), width=6)
    d.ellipse([790, 105, 920, 235], outline=(255, 120, 140), width=6)
    d.arc([805, 120, 905, 220], 0, 360, fill=(255, 120, 140), width=3)
    d.rectangle([262, 112, 340, 178], outline=(255, 209, 102), width=5)
    d.line([(262, 145), (340, 145)], fill=(255, 209, 102), width=4)


def scene_mandu(d):
    d.rectangle([350, 45, 850, 365], fill=(252, 250, 244))
    for x in range(375, 480, 35):
        d.ellipse([x, 30, x + 18, 62], outline=(120, 120, 130), width=5)
    d.line([(500, 45), (500, 365)], fill=(230, 130, 140), width=4)
    for k in range(5):
        d.line([(440, 105 + k * 48), (800 - (k % 2) * 70, 105 + k * 48)], fill=(90, 110, 160), width=5)
    d.polygon([(880, 300), (960, 220), (995, 255), (915, 335)], fill=(255, 180, 40))
    d.polygon([(960, 220), (995, 255), (975, 262), (945, 232)], fill=(60, 60, 70))


def scene_ayvu(d):
    for i, x in enumerate((120, 460, 800)):
        d.rectangle([x, 70, x + 290, 320], outline=(255, 255, 255), width=6)
    d.ellipse([185, 130, 255, 220], fill=(255, 209, 140))
    d.rectangle([170, 215, 270, 300], fill=(90, 140, 220))
    d.rounded_rectangle([520, 95, 720, 175], radius=22, fill=(255, 255, 255))
    d.polygon([(580, 175), (555, 215), (630, 175)], fill=(255, 255, 255))
    d.ellipse([885, 120, 975, 230], fill=(255, 170, 190))
    d.rectangle([875, 225, 985, 300], fill=(140, 200, 120))
    for x in (185, 540, 880):
        d.line([(x, 345), (x + 130, 345)], fill=(255, 209, 102), width=5)


def scene_muiraquita(d):
    d.arc([600, -40, 760, 120], 40, 140, fill=(255, 209, 102), width=7)
    d.ellipse([470, 110, 730, 360], fill=(30, 140, 90))
    d.ellipse([470, 110, 730, 360], outline=(180, 255, 210), width=5)
    d.ellipse([520, 165, 575, 220], fill=(220, 255, 235))
    d.ellipse([625, 165, 680, 220], fill=(220, 255, 235))
    d.ellipse([538, 182, 557, 201], fill=(15, 60, 40))
    d.ellipse([643, 182, 662, 201], fill=(15, 60, 40))
    d.arc([540, 235, 660, 320], 15, 165, fill=(220, 255, 235), width=6)
    d.line([(505, 320), (460, 365)], fill=(30, 140, 90), width=14)
    d.line([(695, 320), (740, 365)], fill=(30, 140, 90), width=14)


def scene_tuitata(d):
    pts = []
    for i in range(41):
        x = 140 + i * 23
        pts.append((x, 235 + 75 * math.sin(i * 0.55)))
    d.line(pts, fill=(255, 120, 40), width=16)
    d.line(pts, fill=(255, 200, 80), width=6)
    hx, hy = pts[-1]
    for a in (-40, 0, 40):
        x2 = hx + 70 * math.cos(math.radians(a)); y2 = hy + 70 * math.sin(math.radians(a))
        d.polygon([(hx, hy - 14), (x2, y2), (hx, hy + 14)], fill=(255, 90, 30))
    d.ellipse([hx - 8, hy - 26, hx + 10, hy - 8], fill=(255, 255, 255))


def scene_urupema(d):
    d.ellipse([350, 55, 850, 330], outline=(255, 255, 255), width=8)
    for x in range(395, 830, 48):
        d.line([(x, 75), (x, 310)], fill=(160, 170, 200), width=3)
    for y in range(95, 320, 42):
        d.line([(365, y), (835, y)], fill=(160, 170, 200), width=3)
    d.rectangle([880, 120, 1060, 240], outline=(255, 209, 102), width=5)
    d.line([(880, 120), (970, 185), (1060, 120)], fill=(255, 209, 102), width=4)
    for x, y in ((250, 300), (950, 320), (300, 110)):
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(255, 209, 102))


def scene_tatupeba(d):
    d.ellipse([300, 120, 830, 350], fill=(150, 125, 95))
    for i in range(5):
        x = 370 + i * 82
        d.arc([x - 30, 105, x + 70, 365], 270, 90, fill=(95, 78, 58), width=9)
    d.polygon([(820, 200), (935, 235), (820, 285)], fill=(170, 145, 112))
    d.ellipse([872, 222, 890, 240], fill=(30, 25, 20))
    d.line([(315, 330), (180, 385)], fill=(150, 125, 95), width=13)
    for x in (400, 560, 720):
        d.line([(x, 348), (x, 385)], fill=(95, 78, 58), width=11)
    d.arc([200, 380, 500, 440], 180, 330, fill=(200, 170, 130), width=6)
    d.arc([650, 380, 950, 440], 210, 360, fill=(200, 170, 130), width=6)


def scene_baquara(d):
    for k in range(5):
        y = 90 + k * 52
        d.line([(200, y), (640 - (k % 3) * 90, y)], fill=(170, 220, 190), width=7)
    d.ellipse([620, 130, 900, 410], outline=(255, 209, 102), width=13)
    d.line([(855, 365), (1010, 500)], fill=(255, 209, 102), width=20)
    d.line([(680, 220), (840, 220)], fill=(255, 160, 90), width=8)
    d.line([(680, 275), (790, 275)], fill=(255, 160, 90), width=8)


def scene_mocambo(d):
    d.rounded_rectangle([300, 90, 900, 340], radius=18, outline=(255, 255, 255), width=7)
    d.rectangle([300, 90, 900, 155], fill=(38, 110, 70))
    d.ellipse([330, 108, 362, 140], fill=(255, 120, 120))
    d.ellipse([378, 108, 410, 140], fill=(255, 209, 102))
    d.rectangle([345, 195, 560, 300], fill=(70, 150, 100))
    d.rectangle([345, 178, 470, 200], fill=(70, 150, 100))
    d.arc([620, 185, 790, 300], 300, 130, fill=(255, 209, 102), width=9)
    d.polygon([(758, 168), (792, 200), (742, 205)], fill=(255, 209, 102))
    d.arc([620, 185, 790, 300], 120, 310, fill=(140, 220, 255), width=9)
    d.polygon([(648, 322), (615, 292), (665, 288)], fill=(140, 220, 255))


def scene_jornaleira(d):
    for i in range(5):
        x = 230 + i * 148
        d.polygon([(x, 80), (x + 148, 80), (x + 126, 132), (x + 22, 132)], fill=(255, 255, 255) if i % 2 else (230, 0, 80))
    d.rectangle([230, 132, 970, 146], fill=(30, 30, 30))
    d.rectangle([330, 180, 560, 330], fill=(252, 250, 244))
    for k in range(3):
        d.line([(360, 225 + k * 36), (530, 225 + k * 36)], fill=(120, 120, 130), width=5)
    d.line([(360, 195), (480, 195)], fill=(30, 30, 30), width=8)
    d.line([(730, 185), (730, 290)], fill=(255, 209, 102), width=11)
    d.polygon([(695, 255), (730, 300), (765, 255)], fill=(255, 209, 102))
    d.rectangle([660, 305, 800, 330], outline=(255, 209, 102), width=5)


def scene_hendu2(d):
    scene_hendu(d)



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
    "cartoes": ((120, 30, 70), (170, 45, 95), scene_cartoes, (255, 255, 255), (255, 120, 140), "cartões", "flashcards de medicina e anatomia"),
    "resenha": ((52, 44, 34), (84, 70, 52), scene_resenha, (250, 246, 236), (255, 209, 102), "resenha", "a web destilada em texto limpo"),
    "pult": ((10, 26, 22), (14, 44, 36), scene_pult, (235, 255, 248), (140, 240, 200), "pult", "o contexto do código no terminal"),
    "fuxico": ((84, 14, 50), (130, 24, 76), scene_fuxico, (255, 255, 255), (255, 160, 190), "fuxico", "subiu, partilhou, está no ar"),
    "guara": ((24, 24, 28), (46, 44, 40), scene_guara, (255, 255, 255), (255, 140, 60), "guará", "a moto customizada em FreeCAD"),
    "indieinabox": ((16, 40, 60), (24, 62, 92), scene_indieinabox, (255, 255, 255), (255, 209, 102), "indieinabox", "a IndieWeb numa caixa só"),
    "hendu": ((8, 52, 34), (12, 78, 50), scene_hendu, (255, 255, 255), (37, 211, 102), "hendu", "áudios e imagens acessíveis no WhatsApp"),
    "ishcondidim": ((30, 30, 54), (48, 46, 84), scene_ishcondidim, (255, 255, 255), (255, 209, 102), "ishcondidim", "correio cifrado com Autocrypt"),
    "kokorosim": ((40, 12, 26), (70, 18, 42), scene_kokorosim, (255, 255, 255), (255, 90, 120), "kokorosim", "o coração em simulação aberta"),
    "lacraia": ((26, 14, 34), (44, 24, 56), scene_lacraia, (255, 255, 255), (255, 209, 102), "La Craia", "rádio por afinidade acústica"),
    "papeli": ((30, 48, 84), (44, 70, 118), scene_papeli, (255, 255, 255), (255, 209, 102), "papeli", "e-mail com papel de carta formal"),
    "paranormARTIr": ((22, 14, 40), (38, 24, 66), scene_paranorm, (255, 255, 255), (200, 160, 255), "paranormARTIr", "regras para o RPG de mesa"),
    "whostyles": ((34, 34, 40), (56, 54, 62), scene_whostyles, (255, 255, 255), (230, 0, 80), "whostyles", "estilos tipográficos em hash"),
    "whostyles-wordpress": ((14, 44, 66), (20, 66, 96), scene_whostyles_wp, (255, 255, 255), (255, 209, 102), "whostyles WP", "o protocolo dentro do WordPress"),
    "zoteroExtract": ((44, 34, 26), (70, 54, 40), scene_zotero, (255, 255, 255), (255, 209, 102), "zoteroExtract", "a geração anterior, em Node"),
    "kvant": ((12, 30, 18), (18, 48, 28), scene_kvant, (240, 255, 244), (255, 209, 102), "kvant", "escrever no terminal, sem firula"),
    "gost": ((20, 34, 58), (32, 52, 88), scene_gost, (255, 255, 255), (120, 240, 170), "gost", "a norma que rege o ecossistema"),
    "svyaz": ((14, 28, 48), (22, 44, 74), scene_svyaz, (255, 255, 255), (255, 209, 102), "svyaz", "cliente HTTP de terminal"),
    "mayak": ((10, 24, 46), (16, 40, 72), scene_mayak, (255, 255, 255), (255, 238, 0), "mayak", "um farol para as tuas páginas"),
    "banca": ((246, 240, 228), (238, 230, 208), scene_banca, (25, 25, 25), (230, 0, 80), "banca", "zines, projetos e código independente"),
    "joaju": ((18, 26, 48), (28, 42, 76), scene_joaju, (255, 255, 255), (255, 209, 102), "joaju", "compilador académico declarativo"),
    "joaju-obsidian": ((24, 20, 36), (40, 32, 58), scene_joaju_obsidian, (245, 240, 255), (170, 150, 230), "joaju-obsidian", "diagramas vivos no Obsidian"),
    "joaju-pedigree": ((16, 36, 44), (24, 56, 66), scene_joaju_pedigree, (255, 255, 255), (255, 180, 200), "joaju-pedigree", "heredogramas clínicos desenhados"),
    "joaju-table": ((52, 22, 22), (80, 34, 32), scene_joaju_table, (255, 255, 255), (255, 209, 102), "joaju-table", "tabelas formais sem briga"),
    "joaju-csv": ((16, 30, 52), (26, 48, 82), scene_joaju_csv, (255, 255, 255), (255, 209, 102), "joaju-csv", "dados tabulares com critério"),
    "joaju-unfurl": ((30, 20, 52), (48, 32, 80), scene_joaju_unfurl, (255, 255, 255), (255, 120, 160), "joaju-unfurl", "cartões de links com segurança"),
    "joaju-web": ((14, 34, 40), (22, 54, 62), scene_joaju_web, (255, 255, 255), (255, 209, 102), "joaju-web", "o compilador no navegador"),
    "lauda": ((40, 30, 60), (64, 46, 90), scene_lauda, (255, 255, 255), (255, 120, 140), "lauda", "o correio da casa, autohospedado"),
    "mandu": ((232, 226, 210), (220, 210, 188), scene_mandu, (40, 40, 50), (200, 60, 80), "mandu", "escrita e estudo com o Joaju"),
    "ayvu": ((24, 40, 66), (36, 62, 100), scene_ayvu, (255, 255, 255), (255, 209, 102), "ayvu", "tirinhas em SVG, quadro a quadro"),
    "muiraquita": ((10, 44, 34), (16, 68, 52), scene_muiraquita, (255, 255, 255), (120, 255, 180), "muiraquita", "cliente para a web aberta"),
    "tuitata": ((30, 16, 10), (52, 26, 14), scene_tuitata, (255, 244, 230), (255, 140, 50), "tuitatá", "a cobra de fogo no terminal"),
    "urupema": ((36, 32, 52), (58, 50, 82), scene_urupema, (255, 255, 255), (255, 209, 102), "urupema", "a peneira do correio em Markdown"),
    "tatupeba": ((46, 38, 26), (72, 58, 40), scene_tatupeba, (255, 250, 240), (255, 209, 102), "tatupeba", "do Zotero para o cofre Obsidian"),
    "baquara-rs": ((14, 34, 28), (22, 54, 44), scene_baquara, (245, 255, 248), (255, 209, 102), "baquara", "perguntas sobre o teu código, local"),
    "mocambo": ((12, 40, 28), (20, 64, 44), scene_mocambo, (255, 255, 255), (120, 240, 170), "mocambo", "arquivos sincronizados, servidor próprio"),
    "jornaleira": ((60, 20, 44), (92, 30, 66), scene_jornaleira, (255, 255, 255), (255, 209, 102), "jornaleira", "instala e atualiza os projetos da Banca"),
}


BANNER_FILES = {"cccp": "cccp-poster.jpg", "navalha": "navalha-poster.jpg"}


def banner_file(name):
    return BANNER_FILES.get(name, f"{name}-banner.png")


def save_variants(im, path):
    if path.suffix == ".jpg":
        im.save(path, quality=84, optimize=True)
    else:
        im.save(path, optimize=True)
    webp = path.with_suffix(".webp")
    im.save(webp, quality=82)
    im.resize((600, 315)).save(path.with_name(path.stem + "-600.webp"), quality=80)
    print(f"{path.name}: {path.stat().st_size // 1024} KB / webp {webp.stat().st_size // 1024} KB")


def special_cccp():
    # Re-exporta o cartaz temático original em 1200x630 (recorte central),
    # com a tagline em faixa discreta no rodapé da imagem.
    path = OUT / "cccp-poster.jpg"
    orig = Path(__file__).resolve().parent.parent / "assets" / "cccp-poster-original.jpg"
    im = Image.open(orig if orig.exists() else path).convert("RGB")
    if im.size == (W, H):
        save_variants(im, path)
        return
    im = im.resize((W, int(im.height * W / im.width)))
    top = (im.height - H) // 2
    im = im.crop((0, top, W, top + H))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([0, H - 64, W, H], fill=(10, 10, 14, 205))
    tag = "— quem confere commits, versões e a norma"
    f = font(REG, 30)
    tw = d.textlength(tag, font=f)
    d.text(((W - tw) / 2, H - 48), tag, font=f, fill=(255, 255, 255))
    save_variants(im, path)


def special_navalha():
    # Compõe o cartaz vertical original (800x1100) sobre fundo de papel:
    # cartaz à direita, nome e tagline à esquerda, tudo em 1200x630.
    path = OUT / "navalha-poster.jpg"
    orig = Path(__file__).resolve().parent.parent / "assets" / "navalha-poster-original.png"
    src_im = Image.open(orig if orig.exists() else path).convert("RGB")
    if src_im.size == (W, H):
        save_variants(src_im, path)
        return
    im, d = base((238, 230, 210), (222, 208, 182))
    poster = src_im.resize((430, int(430 * src_im.height / src_im.width)))
    poster = poster.crop((0, (poster.height - H) // 2, 430, (poster.height - H) // 2 + H)) if poster.height > H else poster
    im.paste(poster, (W - 430, 0))
    d = ImageDraw.Draw(im)
    f_name = font(BOLD, 96)
    d.text((85, 208), "navalha", font=f_name, fill=(178, 44, 36))
    d.text((80, 203), "navalha", font=f_name, fill=(25, 25, 25))
    f_tag = font(REG, 34)
    d.text((84, 330), "— cartazes anti-design", font=f_tag, fill=(25, 25, 25))
    d.text((84, 378), "no fio da navalha", font=f_tag, fill=(90, 80, 66))
    save_variants(im, path)


def main():
    names = sys.argv[1:] or list(SCENES) + ["cccp", "navalha"]
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names:
        if name == "cccp":
            special_cccp()
            continue
        if name == "navalha":
            special_navalha()
            continue
        c1, c2, scene, fg, accent, display, tagline = SCENES[name]
        im, d = base(c1, c2)
        scene(d)
        title_block(d, display, tagline, fg, accent)
        save_variants(im, OUT / banner_file(name))


if __name__ == "__main__":
    main()
