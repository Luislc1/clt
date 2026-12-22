"""Gera os ícones PNG e os SVGs da marca CLT (mídia kit v2).

Ícone claro (padrão): quadrado amarelo da moeda com a moeda em traço de tinta.
Ícone escuro: quadrado de tinta com a moeda amarela cheia e o cifrão em tinta.
A moeda do app (CltSymbol em lib/views/widgets/clt_logo.dart) usa a mesma
geometria, desenhada em 48x48.

Uso: python make_brand.py <pasta assets/brand>
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(sys.argv[1])
SS = 4  # supersampling

GOLD = (0xF7, 0xC9, 0x48, 255)  # Moeda
GOLD_LIGHT = (0xFF, 0xE0, 0x8A, 255)  # brilho
GOLD_DEEP = (0xE9, 0xA8, 0x00, 255)  # aro
COIN_INK = (0x7A, 0x4E, 0x00, 255)  # cifrão da moeda do app
INK = (0x10, 0x20, 0x1A, 255)  # Tinta
WHITE = (255, 255, 255, 255)

DOLLAR = [  # cúbicas do "S" do cifrão
    ((29.5, 18.2), (28.6, 16.4), (26.6, 15.4), (24.0, 15.4)),
    ((24.0, 15.4), (20.6, 15.4), (18.6, 17.1), (18.6, 19.5)),
    ((18.6, 19.5), (18.6, 22.1), (20.9, 23.0), (24.0, 23.8)),
    ((24.0, 23.8), (27.3, 24.6), (29.6, 25.6), (29.6, 28.4)),
    ((29.6, 28.4), (29.6, 31.0), (27.4, 32.6), (24.0, 32.6)),
    ((24.0, 32.6), (21.2, 32.6), (19.1, 31.6), (18.2, 29.6)),
]
STUBS = [((24, 12.4), (24, 15.4)), ((24, 32.6), (24, 35.6))]

# Moeda em traço do ícone claro: aro e cifrão em tinta (unidades de 48).
RING_R, RING_W, OUTLINE_DOLLAR_W = 19.0, 2.4, 3.0


def bezier(p0, p1, p2, p3, n=48):
    pts = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 3
        b = 3 * (1 - t) ** 2 * t
        c = 3 * (1 - t) * t ** 2
        d = t ** 3
        pts.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0],
                    a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return pts


class Coin:
    """Desenha a moeda num ImageDraw, mapeando unidades 48x48 para pixels."""

    def __init__(self, draw, cx, cy, k):
        self.d, self.cx, self.cy, self.k = draw, cx, cy, k

    def p(self, u, v):
        return (self.cx + (u - 24) * self.k, self.cy + (v - 24) * self.k)

    def disc(self, r, fill):
        x, y = self.p(24, 24)
        R = r * self.k
        self.d.ellipse((x - R, y - R, x + R, y + R), fill=fill)

    def ring(self, r, w, fill):
        x, y = self.p(24, 24)
        R, W = r * self.k, w * self.k
        self.d.ellipse((x - R - W / 2, y - R - W / 2, x + R + W / 2, y + R + W / 2),
                       outline=fill, width=max(1, round(W)))

    def arc(self, r, w, start, sweep, fill):
        x, y = self.p(24, 24)
        R, W = r * self.k, w * self.k
        self.d.arc((x - R - W / 2, y - R - W / 2, x + R + W / 2, y + R + W / 2),
                   start, start + sweep, fill=fill, width=max(1, round(W)))
        for ang in (start, start + sweep):  # pontas arredondadas
            a = math.radians(ang)
            self.dot(24 + r * math.cos(a), 24 + r * math.sin(a), w, fill)

    def dot(self, u, v, w, fill):
        x, y = self.p(u, v)
        R = w * self.k / 2
        self.d.ellipse((x - R, y - R, x + R, y + R), fill=fill)

    def stroke(self, pts, w, fill):
        # Carimba discos bem próximos: traço grosso liso, com pontas e junções redondas.
        step = max(0.02, w / 14)
        self.dot(*pts[0], w, fill)
        for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
            dist = math.hypot(u1 - u0, v1 - v0)
            n = max(1, int(dist / step))
            for i in range(1, n + 1):
                t = i / n
                self.dot(u0 + (u1 - u0) * t, v0 + (v1 - v0) * t, w, fill)

    def dollar(self, w, fill):
        pts = []
        for seg in DOLLAR:
            pts.extend(bezier(*seg)[(1 if pts else 0):])
        self.stroke(pts, w, fill)
        for a, b in STUBS:
            self.stroke([a, b], w, fill)

    def outline(self, color):
        """Moeda em traço: aro e cifrão (ícone claro, adaptável e monocromático)."""
        self.ring(RING_R, RING_W, color)
        self.dollar(OUTLINE_DOLLAR_W, color)

    def solid(self, dollar_color):
        """Moeda cheia amarela (ícone escuro)."""
        self.disc(RING_R + RING_W / 2, GOLD)
        self.dollar(OUTLINE_DOLLAR_W, dollar_color)


def render(size, ring_px, background, draw):
    """`ring_px`: raio externo da moeda em pixels; `draw(coin)` desenha nela."""
    S = size * SS
    k = ring_px * SS / (RING_R + RING_W / 2)
    img = Image.new('RGBA', (S, S), background or (0, 0, 0, 0))
    draw(Coin(ImageDraw.Draw(img), S / 2, S / 2, k))
    return img.resize((size, size), Image.LANCZOS)


# ---------- PNG ----------
OUT.mkdir(parents=True, exist_ok=True)
# A moeda ocupa ~55% do lado, como no mídia kit.
ICON_RING = 290
# Android adaptável: a área visível é ~2/3 do quadro de 108 dp.
ADAPTIVE_RING = 196

render(1024, ICON_RING, GOLD, lambda c: c.outline(INK)).convert('RGB').save(OUT / 'app_icon.png')
render(1024, ICON_RING, INK, lambda c: c.solid(INK)).convert('RGB').save(OUT / 'app_icon_dark.png')
# iOS 18 escuro: fundo transparente (o sistema escurece o fundo).
render(1024, ICON_RING, None, lambda c: c.solid(INK)).save(OUT / 'app_icon_dark_transparent.png')
render(1024, ADAPTIVE_RING, None, lambda c: c.outline(INK)).save(OUT / 'app_icon_foreground.png')
render(1024, ADAPTIVE_RING, None, lambda c: c.outline(WHITE)).save(OUT / 'app_icon_monochrome.png')

# ---------- SVG ----------
S_PATH = ('M29.5 18.2C28.6 16.4 26.6 15.4 24 15.4C20.6 15.4 18.6 17.1 18.6 19.5'
          'C18.6 22.1 20.9 23 24 23.8C27.3 24.6 29.6 25.6 29.6 28.4'
          'C29.6 31 27.4 32.6 24 32.6C21.2 32.6 19.1 31.6 18.2 29.6'
          'M24 12.4V15.4M24 32.6V35.6')
SHINE = 'M7.67 17.88A17.6 17.6 0 0 1 17.88 7.67'
WORD = 'M26.4 33.9A14 14 0 1 1 26.4 14.1M38 10V38H56M62 10H84M73 10V38'


def coin_svg():
    """Moeda do app: aro ouro escuro, face amarela, brilho e cifrão marrom."""
    return (
        '<circle cx="24" cy="24" r="23" fill="#E9A800"/>'
        '<circle cx="24" cy="24" r="19.2" fill="#F7C948"/>'
        f'<path d="{SHINE}" fill="none" stroke="#FFE08A" stroke-width="1.6" stroke-linecap="round"/>'
        f'<path d="{S_PATH}" fill="none" stroke="#7A4E00" stroke-width="3.2" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def coin_outline_svg(color):
    return (
        f'<circle cx="24" cy="24" r="{RING_R}" fill="none" stroke="{color}" '
        f'stroke-width="{RING_W}"/>'
        f'<path d="{S_PATH}" fill="none" stroke="{color}" stroke-width="{OUTLINE_DOLLAR_W}" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def word_svg(color):
    return (f'<g transform="translate(60 0)"><path d="{WORD}" fill="none" stroke="{color}" '
            'stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></g>')


def svg(view_w, view_h, body, title='CLT'):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {view_w} {view_h}" '
            f'role="img" aria-label="{title}"><title>{title}</title>{body}</svg>\n')


def icon_svg(bg, coin, title):
    # Mesma escala dos PNGs: raio externo da moeda = 290 de 1024.
    scale = ICON_RING / (RING_R + RING_W / 2)
    off = 512 - 24 * scale
    return svg(1024, 1024, (
        f'<rect width="1024" height="1024" fill="{bg}"/>'
        f'<g transform="translate({off:.2f} {off:.2f}) scale({scale:.4f})">{coin}</g>'
    ), title)


files = {
    'simbolo.svg': svg(48, 48, coin_svg()),
    'simbolo-mono-preto.svg': svg(48, 48, coin_outline_svg('#10201A')),
    'simbolo-mono-branco.svg': svg(48, 48, coin_outline_svg('#FFFFFF')),
    'logo.svg': svg(147, 48, coin_svg() + word_svg('#10201A')),
    'logo-mono-preto.svg': svg(147, 48, coin_outline_svg('#10201A') + word_svg('#10201A')),
    'logo-mono-branco.svg': svg(147, 48, coin_outline_svg('#FFFFFF') + word_svg('#FFFFFF')),
    'app_icon.svg': icon_svg('#F7C948', coin_outline_svg('#10201A'), 'CLT — ícone do app'),
    'app_icon_dark.svg': icon_svg(
        '#10201A',
        f'<circle cx="24" cy="24" r="{RING_R + RING_W / 2}" fill="#F7C948"/>'
        f'<path d="{S_PATH}" fill="none" stroke="#10201A" stroke-width="{OUTLINE_DOLLAR_W}" '
        'stroke-linecap="round" stroke-linejoin="round"/>',
        'CLT — ícone escuro',
    ),
}
for name, content in files.items():
    (OUT / name).write_text(content, encoding='utf-8')

print('ok:', sorted(p.name for p in OUT.iterdir()))
