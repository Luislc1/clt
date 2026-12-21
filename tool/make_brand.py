"""Gera os ícones PNG e os SVGs da marca CLT: moeda amarela sobre fundo verde.

Mesma geometria do CltSymbol (lib/views/widgets/clt_logo.dart), desenhada em 48x48.
Uso: python make_brand.py <pasta assets/brand>
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(sys.argv[1])
SS = 4  # supersampling

GOLD = (0xF7, 0xC8, 0x43, 255)
GOLD_LIGHT = (0xFF, 0xE2, 0x8A, 255)
GOLD_DEEP = (0xC9, 0x8A, 0x12, 255)
GOLD_EDGE = (0xA3, 0x6C, 0x08, 255)
GREEN = (0x13, 0x92, 0x4C)
GREEN_LIGHT = (0x1D, 0xAE, 0x5F)
GREEN_DEEP = (0x0B, 0x6B, 0x37)

DOLLAR = [  # cúbicas do "S" do cifrão
    ((29.5, 18.2), (28.6, 16.4), (26.6, 15.4), (24.0, 15.4)),
    ((24.0, 15.4), (20.6, 15.4), (18.6, 17.1), (18.6, 19.5)),
    ((18.6, 19.5), (18.6, 22.1), (20.9, 23.0), (24.0, 23.8)),
    ((24.0, 23.8), (27.3, 24.6), (29.6, 25.6), (29.6, 28.4)),
    ((29.6, 28.4), (29.6, 31.0), (27.4, 32.6), (24.0, 32.6)),
    ((24.0, 32.6), (21.2, 32.6), (19.1, 31.6), (18.2, 29.6)),
]
STUBS = [((24, 12.4), (24, 15.4)), ((24, 32.6), (24, 35.6))]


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

    def disc(self, r, fill, dy=0.0):
        x, y = self.p(24, 24 + dy)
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

    def full(self):
        self.disc(22, GOLD_EDGE, dy=1.1)  # espessura da moeda
        self.disc(22, GOLD_DEEP)  # aro
        self.disc(19.6, GOLD)  # face
        self.arc(17.6, 1.6, 194.4, 64.8, GOLD_LIGHT)  # brilho
        self.ring(15.6, 1.4, GOLD_DEEP)
        self.dollar(2.8, GOLD_DEEP)


def radial_bg(size):
    """Verde com luz suave no alto, escurecendo para as bordas."""
    mask = Image.radial_gradient('L').resize((int(size * 1.5), int(size * 1.5)), Image.BICUBIC)
    off = int(size * 0.25)
    mask = mask.crop((off, int(off * 0.6), off + size, int(off * 0.6) + size))
    light = Image.new('RGB', (size, size), GREEN_LIGHT)
    deep = Image.new('RGB', (size, size), GREEN_DEEP)
    mid = Image.composite(deep, light, mask)
    return Image.blend(mid, Image.new('RGB', (size, size), GREEN), 0.35).convert('RGBA')


def render(size, coin_r_px, background, shadow):
    S = size * SS
    k = coin_r_px * SS / 22
    img = radial_bg(S) if background else Image.new('RGBA', (S, S), (0, 0, 0, 0))
    if shadow:
        sh = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        Coin(ImageDraw.Draw(sh), S / 2, S / 2 + 1.8 * k, k).disc(22, (4, 40, 20, 120))
        img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(2.2 * k)))
    layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    Coin(ImageDraw.Draw(layer), S / 2, S / 2, k).full()
    img = Image.alpha_composite(img, layer)
    return img.resize((size, size), Image.LANCZOS)


def render_mono(size, coin_r_px):
    S = size * SS
    k = coin_r_px * SS / 22
    mask = Image.new('L', (S, S), 0)
    c = Coin(ImageDraw.Draw(mask), S / 2, S / 2, k)
    c.disc(22, 255)
    c.ring(15.6, 1.6, 0)
    c.dollar(3.0, 0)
    white = Image.new('RGBA', (S, S), (255, 255, 255, 255))
    white.putalpha(mask)
    return white.resize((size, size), Image.LANCZOS)


# ---------- PNG ----------
OUT.mkdir(parents=True, exist_ok=True)
render(1024, 330, background=True, shadow=True).convert('RGB').save(OUT / 'app_icon.png')
render(1024, 290, background=False, shadow=False).save(OUT / 'app_icon_foreground.png')
render_mono(1024, 290).save(OUT / 'app_icon_monochrome.png')

# ---------- SVG ----------
S_PATH = ('M29.5 18.2C28.6 16.4 26.6 15.4 24 15.4C20.6 15.4 18.6 17.1 18.6 19.5'
          'C18.6 22.1 20.9 23 24 23.8C27.3 24.6 29.6 25.6 29.6 28.4'
          'C29.6 31 27.4 32.6 24 32.6C21.2 32.6 19.1 31.6 18.2 29.6'
          'M24 12.4V15.4M24 32.6V35.6')
SHINE = 'M6.95 19.62A17.6 17.6 0 0 1 20.7 6.71'
WORD = 'M26.4 33.9A14 14 0 1 1 26.4 14.1M38 10V38H56M62 10H84M73 10V38'


def coin_svg():
    return (
        '<circle cx="24" cy="24" r="22" fill="#C98A12"/>'
        '<circle cx="24" cy="24" r="19.6" fill="#F7C843"/>'
        f'<path d="{SHINE}" fill="none" stroke="#FFE28A" stroke-width="1.6" stroke-linecap="round"/>'
        '<circle cx="24" cy="24" r="15.6" fill="none" stroke="#C98A12" stroke-width="1.4"/>'
        f'<path d="{S_PATH}" fill="none" stroke="#C98A12" stroke-width="2.8" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def coin_mono_svg(color):
    return (
        f'<circle cx="24" cy="24" r="20.8" fill="none" stroke="{color}" stroke-width="2.4"/>'
        f'<circle cx="24" cy="24" r="15.6" fill="none" stroke="{color}" stroke-width="1.2" '
        'stroke-opacity="0.6"/>'
        f'<path d="{S_PATH}" fill="none" stroke="{color}" stroke-width="2.8" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def word_svg(color):
    return (f'<g transform="translate(60 0)"><path d="{WORD}" fill="none" stroke="{color}" '
            'stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></g>')


def svg(view_w, view_h, body, title='CLT'):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {view_w} {view_h}" '
            f'role="img" aria-label="{title}"><title>{title}</title>{body}</svg>\n')


files = {
    'simbolo.svg': svg(48, 48, coin_svg()),
    'simbolo-mono-preto.svg': svg(48, 48, coin_mono_svg('#06110C')),
    'simbolo-mono-branco.svg': svg(48, 48, coin_mono_svg('#FFFFFF')),
    'logo.svg': svg(147, 48, coin_svg() + word_svg('#F3F6F4')),
    'logo-mono-preto.svg': svg(147, 48, coin_mono_svg('#06110C') + word_svg('#06110C')),
    'logo-mono-branco.svg': svg(147, 48, coin_mono_svg('#FFFFFF') + word_svg('#FFFFFF')),
    'app_icon.svg': svg(1024, 1024, (
        '<defs><radialGradient id="bg" cx="50%" cy="38%" r="75%">'
        '<stop offset="0" stop-color="#1DAE5F"/><stop offset="0.55" stop-color="#13924C"/>'
        '<stop offset="1" stop-color="#0B6B37"/></radialGradient>'
        '<filter id="sh" x="-20%" y="-20%" width="140%" height="140%">'
        '<feGaussianBlur stdDeviation="33"/></filter></defs>'
        '<rect width="1024" height="1024" fill="url(#bg)"/>'
        '<circle cx="512" cy="539" r="330" fill="#04281480" filter="url(#sh)"/>'
        '<g transform="translate(152 152) scale(15)">'
        '<circle cx="24" cy="25.1" r="22" fill="#A36C08"/>' + coin_svg() + '</g>'
    ), 'CLT — ícone do app'),
}
for name, content in files.items():
    (OUT / name).write_text(content, encoding='utf-8')

print('ok:', sorted(p.name for p in OUT.iterdir()))
