#!/usr/bin/env python3
"""Procedural 2D Pixel-Art (Dot) Sprite & Scene Generator for Midnight Teahouse 404 (game04)."""

import math
import os
import random
from PIL import Image

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIXEL_DIR = os.path.join(BASE_DIR, "godot_project", "assets", "pixel")
GUEST_DIR = os.path.join(PIXEL_DIR, "guests")
ICON_DIR = os.path.join(PIXEL_DIR, "icons")
UI_DIR = os.path.join(PIXEL_DIR, "ui")
ENDING_DIR = os.path.join(PIXEL_DIR, "endings")
APP_ICON_PATH = os.path.join(BASE_DIR, "godot_project", "assets", "icon.png")

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]

OUTLINE = (20, 12, 28, 255)


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def lerp_col(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
        int((c1[3] if len(c1) > 3 else 255) + ((c2[3] if len(c2) > 3 else 255) - (c1[3] if len(c1) > 3 else 255)) * t),
    )


def clamp_col(c):
    return (
        max(0, min(255, int(c[0]))),
        max(0, min(255, int(c[1]))),
        max(0, min(255, int(c[2]))),
        max(0, min(255, int(c[3] if len(c) > 3 else 255))),
    )


class PixCanvas:
    """Minimal integer-only pixel buffer (no antialiasing)."""

    def __init__(self, w, h, fill=(0, 0, 0, 0)):
        self.w = w
        self.h = h
        self.img = Image.new("RGBA", (w, h), fill)
        self.px = self.img.load()

    def p(self, x, y, c):
        xi, yi = int(x), int(y)
        if 0 <= xi < self.w and 0 <= yi < self.h:
            if len(c) == 3:
                c = (c[0], c[1], c[2], 255)
            if c[3] == 255:
                self.px[xi, yi] = c
            elif c[3] > 0:
                bg = self.px[xi, yi]
                a = c[3] / 255.0
                ia = 1.0 - a
                if bg[3] == 0:
                    self.px[xi, yi] = c
                else:
                    self.px[xi, yi] = (
                        int(bg[0] * ia + c[0] * a),
                        int(bg[1] * ia + c[1] * a),
                        int(bg[2] * ia + c[2] * a),
                        min(255, int(bg[3] + c[3] * (1.0 - bg[3] / 255.0))),
                    )

    def g(self, x, y):
        xi, yi = int(x), int(y)
        if 0 <= xi < self.w and 0 <= yi < self.h:
            return self.px[xi, yi]
        return (0, 0, 0, 0)

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.p(xx, yy, c)

    def rect_outline(self, x, y, w, h, c):
        x0, y0, x1, y1 = int(x), int(y), int(x + w - 1), int(y + h - 1)
        for xx in range(x0, x1 + 1):
            self.p(xx, y0, c)
            self.p(xx, y1, c)
        for yy in range(y0, y1 + 1):
            self.p(x0, yy, c)
            self.p(x1, yy, c)

    def ellipse(self, cx, cy, rx, ry, c):
        x0, x1 = int(cx - rx - 1), int(cx + rx + 1)
        y0, y1 = int(cy - ry - 1), int(cy + ry + 1)
        rx2, ry2 = max(0.5, rx * rx), max(0.5, ry * ry)
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                dx = xx - cx
                dy = yy - cy
                if (dx * dx) / rx2 + (dy * dy) / ry2 <= 1.0:
                    self.p(xx, yy, c)

    def line(self, x0, y0, x1, y1, c):
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        while True:
            self.p(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def dither_glow(self, cx, cy, radius, col, strength=0.45):
        x0, x1 = max(0, int(cx - radius)), min(self.w - 1, int(cx + radius))
        y0, y1 = max(0, int(cy - radius)), min(self.h - 1, int(cy + radius))
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                d = math.hypot((xx - cx) / 1.15, (yy - cy))
                if d <= radius:
                    falloff = (1.0 - d / radius) ** 1.4
                    thresh = BAYER4[yy & 3][xx & 3] / 16.0
                    if falloff * strength > thresh * 0.65:
                        bg = self.g(xx, yy)
                        if bg[3] > 0:
                            mix = min(0.65, falloff * strength)
                            self.px[xx, yy] = (
                                min(255, int(bg[0] * (1 - mix) + col[0] * mix)),
                                min(255, int(bg[1] * (1 - mix) + col[1] * mix)),
                                min(255, int(bg[2] * (1 - mix) + col[2] * mix)),
                                bg[3],
                            )

    def add_outline(self, col=OUTLINE):
        out = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[x, y][3] == 0:
                    has_nb = False
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                        if 0 <= nx < self.w and 0 <= ny < self.h and self.px[nx, ny][3] > 0:
                            has_nb = True
                            break
                    if has_nb:
                        out.append((x, y))
        for x, y in out:
            self.px[x, y] = col

    def save_rgb(self, path):
        self.img.convert("RGB").save(path, "PNG")

    def save_rgba(self, path):
        self.img.save(path, "PNG")

    def save_scaled(self, path, scale):
        up = self.img.resize((self.w * scale, self.h * scale), Image.Resampling.NEAREST)
        up.save(path, "PNG")


def draw_wood_panel(c, x, y, w, h, base, dark, hi):
    c.rect(x, y, w, h, base)
    c.rect_outline(x, y, w, h, dark)
    c.line(x + 1, y + 1, x + w - 2, y + 1, hi)


def generate_bg_teahouse():
    c = PixCanvas(400, 180, hx("#1A1018"))
    rng = random.Random(4041)

    # Upper wallpaper with subtle damask stripes & dither
    c1, c2 = hx("#23141E"), hx("#2B1925")
    for x in range(400):
        col = c2 if (x // 10) % 2 == 0 else c1
        for y in range(112):
            if (x % 10 == 5) and (y % 12 == 6):
                c.p(x, y, hx("#34202D"))
            else:
                c.p(x, y, col)

    # Warm wood wainscoting below y=98
    c.rect(0, 96, 400, 3, hx("#B8893A"))
    c.rect(0, 99, 400, 2, hx("#4E2D22"))
    for x in range(0, 400, 24):
        draw_wood_panel(c, x + 1, 102, 22, 76, hx("#2A1814"), hx("#160B0C"), hx("#43271F"))

    # Left & Right architectural timber pillars (visible on wide 1558x720 iPhone)
    for px in (4, 380):
        c.rect(px, 0, 16, 180, hx("#2D1814"))
        c.rect(px + 2, 0, 4, 180, hx("#44251E"))
        c.rect(px + 13, 0, 2, 180, hx("#190D0B"))
        c.rect(px - 1, 14, 18, 4, hx("#B8893A"))

    # Framed botanical pictures on outer wings for ultrawide richness
    for fx, lcol in ((10, hx("#4ADE80")), (374, hx("#FDE68A"))):
        # small brass sconce light on pillars
        c.rect(fx + 1, 44, 6, 4, hx("#D4AF37"))
        c.rect(fx + 2, 39, 4, 5, hx("#FEF08A"))
        c.dither_glow(fx + 4, 41, 20, hx("#FACC15"), 0.35)

    # --- LEFT APOTHECARY HERB CABINET (x=32..118, y=22..96) ---
    draw_wood_panel(c, 32, 22, 86, 74, hx("#221312"), hx("#12090A"), hx("#5A3327"))
    c.rect(30, 20, 90, 4, hx("#6B3F2F"))
    c.rect(30, 20, 90, 1, hx("#B8893A"))

    herb_colors = [
        hx("#FDE68A"), hx("#A78BFA"), hx("#B45309"), hx("#38BDF8"),
        hx("#FACC15"), hx("#34D399"), hx("#FFFBEB"), hx("#10B981"),
    ]
    for row in range(2):
        sy = 54 + row * 34
        c.rect(34, sy, 82, 4, hx("#5C372A"))
        c.rect(34, sy, 82, 1, hx("#8B5A3C"))
        for col_i in range(4):
            idx = row * 4 + col_i
            hc = herb_colors[idx]
            jx = 39 + col_i * 19
            jy = sy - 19
            # Glass jar with dark outline
            c.rect(jx, jy + 3, 13, 16, OUTLINE)
            c.rect(jx + 1, jy + 4, 11, 14, hx("#CBD5E1", 70))
            # Herb contents inside jar
            h_dark = clamp_col((hc[0] * 0.65, hc[1] * 0.65, hc[2] * 0.65, 255))
            c.rect(jx + 2, jy + 8, 9, 9, h_dark)
            c.rect(jx + 3, jy + 9, 6, 7, hc)
            # Cork/brass cap + glass highlight
            c.rect(jx + 2, jy, 9, 4, OUTLINE)
            c.rect(jx + 3, jy + 1, 7, 2, hx("#D4AF37"))
            c.line(jx + 2, jy + 5, jx + 2, jy + 14, hx("#FFFFFF", 180))

    # Hanging dried herb bundle above cabinet
    for hx0, hcol in ((46, hx("#4ADE80")), (70, hx("#A78BFA")), (94, hx("#FDE68A"))):
        c.line(hx0, 8, hx0, 19, hx("#B45309"))
        c.rect(hx0 - 2, 12, 5, 6, hcol)
        c.p(hx0, 10, hx("#D4AF37"))

    # --- CENTER ARCHED NIGHT WINDOW (x=142..258, y=14..96) ---
    # Wood & brass outer frame
    c.rect(138, 12, 124, 84, hx("#140C10"))
    c.rect(140, 14, 120, 80, hx("#4A2C22"))
    c.rect_outline(140, 14, 120, 80, hx("#D4AF37"))

    # Night sky inside window (144..256, y=18..90)
    wx0, wy0, wx1, wy1 = 144, 18, 255, 89
    sky_top = hx("#070D20")
    sky_bot = hx("#172546")
    for yy in range(wy0, wy1 + 1):
        t = (yy - wy0) / float(wy1 - wy0)
        sc = lerp_col(sky_top, sky_bot, t)
        for xx in range(wx0, wx1 + 1):
            # Subtle Bayer dither band
            c.p(xx, yy, sc)

    # Pixel stars & twinkling cross stars
    stars = [(156, 26), (172, 34), (190, 23), (206, 38), (222, 25), (244, 46), (162, 48), (214, 52)]
    for sx, sy in stars:
        c.p(sx, sy, hx("#FEF08A"))
    c.p(172, 33, hx("#93C5FD"))
    c.p(172, 35, hx("#93C5FD"))
    c.p(171, 34, hx("#93C5FD"))
    c.p(173, 34, hx("#93C5FD"))

    # Pixel Crescent Moon (top right of window)
    c.ellipse(234, 33, 9, 9, hx("#FEF08A"))
    c.ellipse(234, 33, 7, 7, hx("#FEF9C3"))
    c.ellipse(238, 30, 8, 8, lerp_col(sky_top, sky_bot, 0.2))

    # Distant nocturnal rooftop skyline in window bottom
    roofs = [
        (144, 72, 18, 18), (162, 66, 22, 24), (184, 75, 16, 15),
        (200, 62, 24, 28), (224, 70, 16, 20), (240, 65, 16, 25)
    ]
    for rx, ry, rw, rh in roofs:
        c.rect(rx, ry, rw, rh, hx("#0A0F20"))
        # Warm glowing tiny city windows
        for wy_p in range(ry + 4, 86, 5):
            for wx_p in range(rx + 3, rx + rw - 3, 5):
                if rng.random() < 0.45:
                    c.rect(wx_p, wy_p, 2, 3, hx("#FBBF24"))

    # Window cross mullions & sill
    c.rect(198, 18, 4, 72, hx("#4E2E22"))
    c.rect(199, 18, 1, 72, hx("#784836"))
    c.rect(144, 52, 112, 3, hx("#4E2E22"))
    c.rect(144, 52, 112, 1, hx("#784836"))
    c.rect(136, 90, 128, 6, hx("#5C372A"))
    c.rect(136, 90, 128, 1, hx("#D4AF37"))

    # --- RIGHT WALL CLOCK (04:04) & MENU BOARD ---
    # Brass pocket-style wall clock at cx=298, cy=40
    c.ellipse(298, 40, 16, 16, OUTLINE)
    c.ellipse(298, 40, 15, 15, hx("#D4AF37"))
    c.ellipse(298, 40, 12, 12, hx("#FEF9E7"))
    # Hour & minute marks
    for ax, ay in ((298, 30), (298, 50), (288, 40), (308, 40)):
        c.p(ax, ay, hx("#78350F"))
    # Hands showing ~04:04
    c.line(298, 40, 304, 44, hx("#1E293B"))
    c.line(298, 40, 302, 31, hx("#991B1B"))
    c.p(298, 40, hx("#D4AF37"))

    # Framed chalkboard menu (x=326..366, y=24..72)
    draw_wood_panel(c, 324, 22, 46, 52, hx("#121A18"), hx("#5C372A"), hx("#D4AF37"))
    # Tiny chalk lines ("404 TEA")
    for ly, lw in ((30, 26), (36, 32), (44, 20), (50, 28), (58, 22), (64, 18)):
        c.rect(330, ly, lw, 2, hx("#E2E8F0") if ly != 30 else hx("#FDE68A"))

    # Cozy hanging shelf below clock with potted pixel plant
    c.rect(282, 78, 86, 4, hx("#5C372A"))
    c.rect(282, 78, 86, 1, hx("#8B5A3C"))
    # Terracotta pot + pixel fern
    c.rect(290, 68, 12, 10, OUTLINE)
    c.rect(291, 69, 10, 8, hx("#B45309"))
    c.rect(289, 67, 14, 3, hx("#D97706"))
    for lx, ly in ((296, 63), (293, 61), (299, 61), (290, 64), (302, 64), (296, 58)):
        c.rect(lx - 1, ly - 1, 3, 3, hx("#22C55E"))
        c.p(lx, ly, hx("#86EFAC"))
    # Copper tea canister beside pot
    c.rect(314, 65, 11, 13, OUTLINE)
    c.rect(315, 66, 9, 11, hx("#9A3412"))
    c.rect(315, 66, 2, 11, hx("#F59E0B"))
    c.rect(316, 63, 7, 3, hx("#D4AF37"))

    # --- TOP CENTER HANGING BRASS LANTERN ---
    c.rect(199, 0, 2, 9, hx("#140C10"))
    c.rect(193, 8, 14, 4, hx("#D4AF37"))
    c.rect(195, 12, 10, 3, hx("#FEF08A"))
    # Warm Bayer-dithered lantern glow cone
    c.dither_glow(200, 20, 64, hx("#FBBF24"), 0.28)
    c.dither_glow(74, 48, 36, hx("#FDE68A"), 0.14)

    c.save_rgb(os.path.join(PIXEL_DIR, "bg_teahouse.png"))


def generate_fg_counter():
    c = PixCanvas(400, 74, (0, 0, 0, 0))
    # Counter top perspective plank (y=0..9)
    c.rect(0, 0, 400, 1, OUTLINE)
    c.rect(0, 1, 400, 8, hx("#6B3E2E"))
    for xx in range(0, 400, 32):
        c.line(xx, 2, xx + 20, 2, hx("#854F3B"))
        c.line(xx + 6, 5, xx + 26, 5, hx("#542E21"))
    # Brass front edge rail (y=9..12)
    c.rect(0, 9, 400, 1, hx("#FDE68A"))
    c.rect(0, 10, 400, 2, hx("#D4AF37"))
    c.rect(0, 12, 400, 1, OUTLINE)
    # Mahogany counter apron + recessed front panels (y=13..74)
    c.rect(0, 13, 400, 61, hx("#321A15"))
    c.rect(0, 13, 400, 2, hx("#1E0E0C"))
    for px in range(4, 396, 66):
        draw_wood_panel(c, px, 18, 60, 52, hx("#271310"), hx("#180A09"), hx("#492720"))

    # Small brass service bell on left of counter (x=108, y=2)
    bell = PixCanvas(14, 10, (0, 0, 0, 0))
    bell.rect(1, 7, 12, 2, hx("#451A03"))
    bell.rect(2, 4, 10, 3, hx("#D4AF37"))
    bell.rect(4, 2, 6, 2, hx("#FEF08A"))
    bell.rect(6, 1, 2, 1, hx("#FFFBEB"))
    bell.add_outline()
    for y in range(10):
        for x in range(14):
            if bell.g(x, y)[3] > 0:
                c.p(106 + x, -3 + y if y >= 3 else 0, bell.g(x, y))

    # Cream embroidered coaster on counter right (x=242..268, y=2..8)
    c.rect(244, 2, 24, 6, hx("#E2D6B5"))
    c.rect_outline(244, 2, 24, 6, hx("#B49A70"))
    c.rect(246, 3, 20, 4, hx("#FFFBEB"))

    c.save_rgba(os.path.join(PIXEL_DIR, "fg_counter.png"))


def generate_bg_title():
    c = PixCanvas(400, 180, hx("#090C1C"))
    rng = random.Random(4049)

    # Moonlit night sky with Bayer gradient
    top_sky, mid_sky = hx("#060918"), hx("#151B36")
    for y in range(132):
        t = y / 132.0
        col = lerp_col(top_sky, mid_sky, t)
        for x in range(400):
            c.p(x, y, col)

    # Stars & crescent moon top-left
    for _ in range(42):
        c.p(rng.randint(8, 392), rng.randint(6, 95), hx("#FEF08A") if rng.random() > 0.35 else hx("#93C5FD"))
    c.ellipse(62, 34, 13, 13, hx("#FEF08A"))
    c.ellipse(67, 30, 11, 11, lerp_col(top_sky, mid_sky, 0.25))

    # Distant nocturnal rooftops left/right
    for rx, ry, rw, rh in ((0, 74, 84, 58), (316, 68, 84, 64), (70, 86, 46, 46), (284, 82, 48, 50)):
        c.rect(rx, ry, rw, rh, hx("#0D1226"))
        for wy in range(ry + 8, 124, 10):
            for wx in range(rx + 6, rx + rw - 6, 10):
                if rng.random() < 0.35:
                    c.rect(wx, wy, 4, 5, hx("#F59E0B", 160))

    # Teahouse storefront (x=104..296, y=38..134)
    # Pitched roof + chimney with faint steam
    for row in range(22):
        inset = 22 - row
        c.rect(100 + inset, 26 + row, 200 - inset * 2, 1, hx("#2A1822") if row % 3 else hx("#3D2430"))
    c.rect(98, 48, 204, 4, hx("#D4AF37"))
    c.rect(104, 52, 192, 82, hx("#241418"))
    c.rect_outline(104, 52, 192, 82, hx("#140C10"))

    # Glowing warm storefront windows & wooden door
    # Door center-left (124..156, y=72..134)
    draw_wood_panel(c, 122, 70, 36, 64, hx("#4E2C22"), hx("#140C10"), hx("#D4AF37"))
    c.rect(128, 76, 24, 24, hx("#F59E0B"))
    c.rect(130, 78, 20, 20, hx("#FEF08A"))
    c.rect(150, 104, 3, 4, hx("#FDE68A"))

    # Big warm bay window right (168..282, y=66..114)
    c.rect(166, 64, 118, 52, hx("#140C10"))
    c.rect(168, 66, 114, 48, hx("#92400E"))
    c.rect(170, 68, 110, 44, hx("#FBBF24"))
    c.rect(174, 72, 102, 36, hx("#FEF3C7"))
    # Subtle varied jar/lantern silhouettes inside window
    for idx_j, jx in enumerate(range(176, 268, 15)):
        jh = 9 if idx_j % 2 == 0 else 12
        c.rect(jx, 108 - jh, 6, jh, hx("#78350F"))
        c.rect(jx + 1, 108 - jh - 2, 4, 2, hx("#B45309"))
    c.ellipse(225, 76, 7, 4, hx("#FDE047"))
    # Mullions
    c.rect(204, 66, 3, 48, hx("#3B2118"))
    c.rect(242, 66, 3, 48, hx("#3B2118"))
    c.rect(168, 88, 114, 3, hx("#3B2118"))
    c.rect(164, 114, 122, 5, hx("#5C372A"))

    # Hanging shop sign "404" with pixel lettering
    c.rect(86, 56, 20, 2, hx("#D4AF37"))
    draw_wood_panel(c, 81, 58, 24, 14, hx("#2E1A18"), hx("#D4AF37"), hx("#FEF08A"))
    # Tiny "404" pixel dots
    for dx in (86, 98):
        c.rect(dx, 62, 1, 3, hx("#FEF08A"))
        c.rect(dx + 2, 62, 1, 5, hx("#FEF08A"))
        c.rect(dx + 1, 64, 1, 1, hx("#FEF08A"))
    c.rect_outline(92, 62, 4, 5, hx("#FEF08A"))

    # Wet rainy cobblestone street (y=134..180)
    for y in range(134, 180):
        c.rect(0, y, 400, 1, hx("#121728") if (y % 4) else hx("#0C101E"))
    for y in range(136, 180, 5):
        off = (y % 2) * 8
        for x in range(off, 400, 16):
            c.rect(x + 1, y, 12, 3, hx("#1B233B"))
            # Wet reflections under shop window
            if 125 <= x <= 280 and rng.random() < 0.72:
                c.rect(x + 2, y + 1, 9, 2, hx("#F59E0B", 115) if rng.random() < 0.7 else hx("#FEF08A", 130))

    c.dither_glow(225, 90, 95, hx("#F59E0B"), 0.34)
    c.dither_glow(140, 92, 55, hx("#FBBF24"), 0.25)

    c.save_rgb(os.path.join(PIXEL_DIR, "bg_title.png"))


def generate_props():
    # 1. Brass gooseneck kettle (36x32)
    k = PixCanvas(36, 32)
    # Body
    k.ellipse(19, 19, 9, 8, hx("#B45309"))
    k.ellipse(19, 18, 7, 6, hx("#D97706"))
    k.rect(14, 14, 3, 7, hx("#FDE68A"))  # specular highlight
    k.rect(13, 25, 12, 2, hx("#78350F"))  # base
    # Lid & knob
    k.rect(14, 10, 10, 3, hx("#F59E0B"))
    k.rect(17, 7, 4, 3, hx("#FEF08A"))
    # Gooseneck spout (left)
    k.line(11, 21, 5, 13, hx("#B45309"))
    k.line(12, 21, 6, 13, hx("#F59E0B"))
    k.rect(4, 11, 3, 2, hx("#FDE68A"))
    # Handle (right)
    k.rect(27, 13, 5, 2, hx("#451A03"))
    k.rect(30, 15, 2, 7, hx("#451A03"))
    k.rect(27, 21, 4, 2, hx("#451A03"))
    k.add_outline()
    k.save_rgba(os.path.join(PIXEL_DIR, "prop_kettle.png"))

    # 2. Teacup base + 3. Dynamic tea liquid mask (32x28)
    cup = PixCanvas(32, 28)
    mask = PixCanvas(32, 28)
    # Saucer
    cup.ellipse(15, 22, 12, 3, hx("#CBD5E1"))
    cup.ellipse(15, 21, 10, 2, hx("#FFFBEB"))
    # Handle
    cup.rect(23, 12, 4, 2, hx("#FFFBEB"))
    cup.rect(25, 14, 2, 4, hx("#E2D6B5"))
    cup.rect(23, 18, 3, 2, hx("#CBD5E1"))
    # Bowl
    cup.rect(7, 11, 16, 8, hx("#FFFBEB"))
    cup.rect(8, 18, 14, 3, hx("#E2D6B5"))
    cup.rect(9, 13, 3, 6, hx("#FFFFFF"))
    # Gold rim
    cup.ellipse(15, 10, 8, 3, hx("#D4AF37"))
    cup.ellipse(15, 10, 6, 2, hx("#475569"))  # interior rim under tea

    # Pure white liquid mask pixels strictly inside rim
    mask.ellipse(15, 10, 6, 2, (255, 255, 255, 255))

    cup.add_outline()
    cup.save_rgba(os.path.join(PIXEL_DIR, "prop_cup_base.png"))
    mask.save_rgba(os.path.join(PIXEL_DIR, "prop_cup_liquid_mask.png"))


def draw_guest_portrait(gid, expr):
    """Draw a hand-crafted 64x76 pixel-art portrait with distinct features & 3 expressions."""
    c = PixCanvas(64, 76)
    cx = 32

    palettes = {
        "domino": {"coat": hx("#1E3A5F"), "coat_hi": hx("#3B5998"), "coat_sh": hx("#0F1E33"), "skin": hx("#F59E0B"), "skin2": hx("#FDE6D2"), "hair": hx("#EA580C")},
        "eve":    {"coat": hx("#3F6212"), "coat_hi": hx("#65A30D"), "coat_sh": hx("#1A2E05"), "skin": hx("#FDE6D2"), "skin2": hx("#F5C6AA"), "hair": hx("#166534")},
        "gear":   {"coat": hx("#573520"), "coat_hi": hx("#854D27"), "coat_sh": hx("#2B170C"), "skin": hx("#FDE6D2"), "skin2": hx("#EAB89B"), "hair": hx("#CBD5E1")},
        "bella":  {"coat": hx("#6B1D3A"), "coat_hi": hx("#9D2B54"), "coat_sh": hx("#3D0D20"), "skin": hx("#FEF3E2"), "skin2": hx("#F5D0C5"), "hair": hx("#2A1029")},
        "noah":   {"coat": hx("#1D4ED8"), "coat_hi": hx("#3B82F6"), "coat_sh": hx("#1E3A8A"), "skin": hx("#FEF3E2"), "skin2": hx("#F5D0B5"), "hair": hx("#475569")},
        "sera":   {"coat": hx("#4C1D95"), "coat_hi": hx("#7C3AED"), "coat_sh": hx("#2E1065"), "skin": hx("#FEF3E2"), "skin2": hx("#E9D5FF"), "hair": hx("#312E81")},
    }[gid]

    # 1. Back hair for long-haired characters
    if gid in ("bella", "eve", "sera"):
        back_col = palettes["hair"]
        c.ellipse(cx, 33, 18, 20, back_col)
        c.rect(cx - 17, 34, 34, 24, back_col)

    # 2. Shoulders / Cloak / Outfit (y=48..75) with curved shading instead of flat blocks
    c.ellipse(cx, 66, 22, 16, palettes["coat"])
    c.rect(cx - 21, 57, 42, 19, palettes["coat"])
    # Curved top-left shoulder highlight & right/bottom fold shadow
    c.line(cx - 19, 55, cx - 10, 51, palettes["coat_hi"])
    c.line(cx - 20, 56, cx - 11, 52, palettes["coat_hi"])
    c.rect(cx - 20, 59, 4, 15, palettes["coat_hi"])
    c.rect(cx + 15, 57, 5, 18, palettes["coat_sh"])
    c.line(cx + 11, 52, cx + 19, 56, palettes["coat_sh"])

    # Character outfit details
    if gid == "domino":
        # Cream shirt collar + coat lapels + gold buttons + brown mail strap
        c.rect(cx - 6, 50, 12, 10, hx("#FFFBEB"))
        c.line(cx - 7, 51, cx - 2, 60, hx("#3B5998"))
        c.line(cx + 7, 51, cx + 2, 60, hx("#0F1E33"))
        c.line(cx - 14, 52, cx + 10, 74, hx("#78350F"))
        c.line(cx - 13, 52, cx + 11, 74, hx("#92400E"))
        c.rect(cx - 1, 63, 2, 2, hx("#FACC15"))
        c.rect(cx - 1, 69, 2, 2, hx("#FACC15"))
    elif gid == "eve":
        # Warm cream turtleneck + botanical strap + leaf pin
        c.rect(cx - 6, 48, 12, 7, hx("#FEF3C7"))
        c.rect(cx - 10, 55, 20, 20, hx("#365314"))
        c.line(cx - 10, 55, cx - 10, 75, hx("#65A30D"))
        c.rect(cx + 6, 60, 4, 4, hx("#4ADE80"))
    elif gid == "gear":
        # White shirt, red tie, leather vest + brass pocket-watch chain
        c.rect(cx - 6, 50, 12, 16, hx("#F8FAFC"))
        c.rect(cx - 2, 52, 4, 13, hx("#B91C1C"))
        c.line(cx - 10, 62, cx, 67, hx("#FACC15"))
        c.line(cx, 67, cx + 10, 62, hx("#FACC15"))
    elif gid == "bella":
        # Cream lace collar + crimson ruby brooch
        c.rect(cx - 10, 51, 20, 5, hx("#FFFBEB"))
        c.rect(cx - 2, 54, 4, 5, hx("#F43F5E"))
        c.p(cx - 1, 55, hx("#FECDD3"))
    elif gid == "noah":
        # Golden scarf around neck
        c.rect(cx - 11, 49, 22, 7, hx("#F59E0B"))
        c.rect(cx - 9, 50, 18, 3, hx("#FDE68A"))
        c.rect(cx + 4, 55, 6, 13, hx("#F59E0B"))
        c.rect(cx + 5, 56, 4, 10, hx("#D97706"))
    elif gid == "sera":
        # Gold-trimmed fortune teller stole
        c.rect(cx - 12, 50, 24, 5, hx("#D4AF37"))
        c.rect(cx - 6, 54, 12, 20, hx("#1E1B4B"))
        c.p(cx, 62, hx("#FEF08A"))

    # Neck with subtle chin shadow
    c.rect(cx - 4, 46, 8, 6, palettes["skin2"])
    c.rect(cx - 4, 46, 8, 2, hx("#D6A58A") if gid != "sera" else hx("#D8B4FE"))

    # 3. Head shape (cx=32, cy=32, r=13x15)
    c.ellipse(cx, 32, 13, 14, palettes["skin"])
    c.ellipse(cx, 34, 11, 11, palettes["skin2"] if gid == "domino" else palettes["skin"])
    if gid == "domino":
        # Tapered fox cheeks + softer snout transition
        c.rect(cx - 12, 27, 3, 6, hx("#EA580C"))
        c.rect(cx + 10, 27, 3, 6, hx("#EA580C"))
        c.p(cx - 10, 33, hx("#F59E0B"))
        c.p(cx + 10, 33, hx("#F59E0B"))

    # 4. Facial Expressions (neutral | happy | weird)
    eye_y = 33
    lx, rx = cx - 5, cx + 5
    eye_dark = hx("#1E1B2E")
    if expr == "happy":
        # Happy curved eyes ^ ^
        for ex in (lx, rx):
            c.rect(ex - 2, eye_y, 5, 1, eye_dark)
            c.p(ex - 3, eye_y + 1, eye_dark)
            c.p(ex + 3, eye_y + 1, eye_dark)
        # Warm rosy blush pixels
        c.rect(lx - 4, eye_y + 3, 3, 2, hx("#FB7185", 170))
        c.rect(rx + 2, eye_y + 3, 3, 2, hx("#FB7185", 170))
        # Smile
        c.rect(cx - 2, 41, 5, 1, hx("#9F1239"))
        c.p(cx - 3, 40, hx("#9F1239"))
        c.p(cx + 3, 40, hx("#9F1239"))
    elif expr == "weird":
        # Shocked wide white sclera + tiny pupils + sweat drop
        for ex in (lx, rx):
            c.rect(ex - 2, eye_y - 2, 5, 5, hx("#FFFFFF"))
            c.rect(ex, eye_y, 2, 2, eye_dark)
        # Wavy open mouth
        c.rect(cx - 2, 40, 5, 3, hx("#9F1239"))
        c.p(cx, 41, hx("#FDA4AF"))
        # Sweat drop on temple
        c.rect(cx + 10, 26, 2, 4, hx("#38BDF8"))
        c.p(cx + 10, 25, hx("#BAE6FD"))
    else:
        # Crisp expressive pixel eyes with white glint
        for ex in (lx, rx):
            c.rect(ex - 1, eye_y - 1, 3, 4, eye_dark)
            c.p(ex - 1, eye_y - 1, hx("#FFFFFF"))
        # Nose & calm mouth
        c.p(cx, 37, hx("#D97706") if gid != "domino" else hx("#1E1B2E"))
        c.rect(cx - 2, 40, 5, 1, hx("#9F1239"))

    # Character eyebrows
    brow_col = hx("#F8FAFC") if gid == "gear" else palettes["hair"]
    c.rect(lx - 2, eye_y - 4, 4, 1, brow_col)
    c.rect(rx - 1, eye_y - 4, 4, 1, brow_col)

    # 5. Front Hair, Ears, Hats & Character Props
    if gid == "domino":
        # Fox ears
        for dy in range(11):
            w = max(1, 7 - dy // 2)
            c.rect(cx - 13, 19 - dy, w, 1, hx("#EA580C"))
            c.rect(cx + 13 - w + 1, 19 - dy, w, 1, hx("#EA580C"))
            if 2 <= dy <= 7:
                c.rect(cx - 11, 19 - dy, max(1, w - 3), 1, hx("#FEF3C7"))
                c.rect(cx + 10, 19 - dy, max(1, w - 3), 1, hx("#FEF3C7"))
        # Navy postman cap + visor + gold emblem
        c.rect(cx - 11, 13, 22, 8, hx("#1E293B"))
        c.rect(cx - 13, 19, 26, 3, hx("#0F172A"))
        c.rect(cx - 2, 15, 4, 3, hx("#FACC15"))
    elif gid == "eve":
        # Layered green bangs + tapered side locks + emerald flower clip + round glasses
        c.ellipse(cx, 20, 14, 7, hx("#166534"))
        c.rect(cx - 14, 21, 4, 10, hx("#15803D"))
        c.rect(cx - 13, 31, 2, 4, hx("#15803D"))
        c.rect(cx + 11, 21, 4, 10, hx("#15803D"))
        c.rect(cx + 12, 31, 2, 4, hx("#15803D"))
        c.rect(cx - 6, 22, 12, 3, hx("#15803D"))
        c.rect(cx - 3, 24, 5, 2, hx("#22C55E"))
        # Emerald flower clip
        c.rect(cx + 9, 17, 5, 5, hx("#4ADE80"))
        c.p(cx + 11, 19, hx("#FEF08A"))
        # Round brass glasses
        c.rect_outline(lx - 3, eye_y - 2, 7, 6, hx("#D4AF37"))
        c.rect_outline(rx - 3, eye_y - 2, 7, 6, hx("#D4AF37"))
        c.line(lx + 4, eye_y, rx - 4, eye_y, hx("#D4AF37"))
    elif gid == "gear":
        # Silver swept hair + bushy mustache + brass monocle
        c.ellipse(cx, 20, 14, 7, hx("#94A3B8"))
        c.rect(cx - 13, 21, 3, 8, hx("#CBD5E1"))
        c.rect(cx + 11, 21, 3, 8, hx("#CBD5E1"))
        # Handlebar silver mustache
        c.rect(cx - 6, 38, 13, 3, hx("#E2E8F0"))
        c.p(cx - 7, 37, hx("#CBD5E1"))
        c.p(cx + 7, 37, hx("#CBD5E1"))
        # Brass monocle on right eye + chain
        c.rect_outline(rx - 3, eye_y - 2, 7, 6, hx("#FACC15"))
        c.line(rx + 4, eye_y + 2, rx + 5, 48, hx("#D4AF37"))
    elif gid == "bella":
        # Tapered dark plum wavy bangs + crimson rose hairpiece
        c.ellipse(cx, 20, 14, 7, hx("#31102F"))
        c.rect(cx - 14, 21, 4, 12, hx("#4A1942"))
        c.rect(cx - 13, 33, 2, 5, hx("#4A1942"))
        c.rect(cx + 11, 21, 4, 12, hx("#4A1942"))
        c.rect(cx + 12, 33, 2, 5, hx("#4A1942"))
        c.rect(cx - 7, 22, 14, 3, hx("#4A1942"))
        c.rect(cx - 12, 16, 6, 6, hx("#E11D48"))
        c.rect(cx - 11, 17, 3, 3, hx("#FB7185"))
        # Pearl earrings
        c.rect(cx - 14, 38, 2, 2, hx("#FFFBEB"))
        c.rect(cx + 13, 38, 2, 2, hx("#FFFBEB"))
    elif gid == "noah":
        # Tousled slate-blue boyish bangs (tapered strands)
        c.ellipse(cx, 20, 14, 7, hx("#334155"))
        c.rect(cx - 13, 22, 3, 6, hx("#475569"))
        c.rect(cx + 11, 22, 3, 6, hx("#475569"))
        for bx, bh in ((cx - 8, 4), (cx - 4, 5), (cx, 4), (cx + 4, 5)):
            c.rect(bx, 22, 2, bh, hx("#64748B"))
            c.p(bx + 1, 22 + bh, hx("#475569"))
        # Tiny golden clockwork sparrow TICK perched on left shoulder!
        tcx, tcy = 14, 49
        c.ellipse(tcx, tcy, 5, 4, hx("#FACC15"))
        c.ellipse(tcx + 2, tcy - 3, 3, 3, hx("#FDE047"))
        c.rect(tcx - 3, tcy - 1, 5, 3, hx("#D97706"))  # wing
        c.rect(tcx + 5, tcy - 3, 3, 2, hx("#EA580C"))  # beak
        c.p(tcx + 3, tcy - 4, hx("#0F172A"))  # bird eye
        c.line(tcx - 5, tcy - 4, tcx - 7, tcy - 6, hx("#D4AF37"))  # wind-up key
    elif gid == "sera":
        # Starry midnight fortune-teller veil + crescent crown + tapered bangs
        c.ellipse(cx, 19, 16, 9, hx("#1E1B4B"))
        c.rect(cx - 16, 20, 4, 20, hx("#1E1B4B"))
        c.rect(cx - 15, 40, 3, 8, hx("#1E1B4B"))
        c.rect(cx + 13, 20, 4, 20, hx("#1E1B4B"))
        c.rect(cx + 13, 40, 3, 8, hx("#1E1B4B"))
        c.rect(cx - 8, 22, 16, 3, hx("#312E81"))
        c.rect(cx - 5, 24, 10, 2, hx("#4338CA"))
        # Golden crescent moon forehead circlet + star speckles
        c.rect(cx - 2, 16, 5, 4, hx("#FEF08A"))
        c.rect(cx - 1, 15, 3, 3, hx("#1E1B4B"))
        c.p(cx - 10, 17, hx("#FDE68A"))
        c.p(cx + 9, 17, hx("#FDE68A"))

    c.add_outline()
    c.save_rgba(os.path.join(GUEST_DIR, f"guest_{gid}_{expr}.png"))


def save_icon_16(name, draw_fn):
    c = PixCanvas(16, 16)
    draw_fn(c)
    c.add_outline()
    c.save_scaled(os.path.join(ICON_DIR, f"{name}.png"), 2)


def generate_icons():
    # Tea bases (leaf & tin motifs)
    def make_base_fn(col_main, col_hi, col_sh):
        def fn(c):
            # Tea leaf emblem + shimmering drop
            for dy in range(9):
                w = 6 - abs(dy - 4)
                c.rect(8 - w // 2, 3 + dy, w + 2, 1, col_main)
            c.rect(6, 5, 2, 4, col_hi)
            c.line(4, 12, 11, 4, col_sh)
            c.p(11, 3, col_hi)
        return fn

    save_icon_16("base_black", make_base_fn(hx("#991B1B"), hx("#F59E0B"), hx("#450A0A")))
    save_icon_16("base_green", make_base_fn(hx("#4D7C0F"), hx("#A3E635"), hx("#1A2E05")))
    save_icon_16("base_rooibos", make_base_fn(hx("#C2410C"), hx("#FDBA74"), hx("#7C2D12")))
    save_icon_16("base_white", make_base_fn(hx("#E2D6B5"), hx("#FFFBEB"), hx("#94A3B8")))

    # Herbs
    def ic_chamomile(c):
        # White petals around golden center
        for px, py in ((7, 3), (8, 3), (7, 10), (8, 10), (4, 6), (4, 7), (11, 6), (11, 7), (5, 4), (10, 4), (5, 9), (10, 9)):
            c.rect(px, py, 2, 2, hx("#FFFBEB"))
        c.rect(6, 5, 4, 4, hx("#FACC15"))
        c.line(8, 11, 8, 13, hx("#4ADE80"))

    def ic_lavender(c):
        c.line(8, 4, 8, 13, hx("#22C55E"))
        for bx, by in ((6, 3), (9, 4), (6, 6), (9, 7), (6, 9), (9, 9)):
            c.rect(bx, by, 2, 2, hx("#A78BFA"))
            c.p(bx, by, hx("#DDD6FE"))

    def ic_cinnamon(c):
        # Twin cinnamon spice quills
        c.rect(4, 4, 4, 9, hx("#B45309"))
        c.rect(5, 5, 1, 7, hx("#F59E0B"))
        c.rect(8, 3, 4, 9, hx("#92400E"))
        c.rect(9, 4, 1, 7, hx("#D97706"))
        c.p(5, 3, hx("#FDE68A"))
        c.p(9, 2, hx("#FDE68A"))

    def ic_mint(c):
        c.rect(3, 6, 5, 5, hx("#0284C7"))
        c.rect(4, 7, 3, 3, hx("#7DD3FC"))
        c.rect(7, 4, 6, 6, hx("#0EA5E9"))
        c.rect(8, 5, 3, 3, hx("#BAE6FD"))
        c.line(7, 10, 7, 13, hx("#38BDF8"))

    def ic_yuzu(c):
        c.ellipse(8, 8, 5, 5, hx("#EAB308"))
        c.ellipse(8, 8, 4, 4, hx("#FEF08A"))
        c.p(8, 8, hx("#FFFFFF"))
        c.rect(9, 2, 3, 2, hx("#4ADE80"))

    def ic_moss(c):
        c.rect(4, 9, 8, 4, hx("#065F46"))
        c.rect(5, 5, 6, 5, hx("#10B981"))
        c.rect(6, 3, 4, 4, hx("#6EE7B7"))
        c.p(7, 4, hx("#ECFDF5"))

    def ic_jasmine(c):
        c.line(8, 9, 8, 13, hx("#16A34A"))
        c.rect(5, 4, 6, 5, hx("#FFFBEB"))
        c.rect(6, 3, 4, 2, hx("#FFFFFF"))
        c.rect(6, 8, 4, 2, hx("#FDE68A"))

    def ic_rosemary(c):
        c.line(5, 13, 11, 3, hx("#047857"))
        for x, y in ((6, 10), (9, 10), (7, 8), (10, 7), (8, 5), (11, 5)):
            c.rect(x, y, 2, 2, hx("#34D399"))

    save_icon_16("herb_chamomile", ic_chamomile)
    save_icon_16("herb_lavender", ic_lavender)
    save_icon_16("herb_cinnamon", ic_cinnamon)
    save_icon_16("herb_mint", ic_mint)
    save_icon_16("herb_yuzu", ic_yuzu)
    save_icon_16("herb_moss", ic_moss)
    save_icon_16("herb_jasmine", ic_jasmine)
    save_icon_16("herb_rosemary", ic_rosemary)

    # Toppings
    def ic_honey(c):
        c.rect(6, 3, 4, 3, hx("#FDE047"))
        c.rect(5, 6, 6, 5, hx("#F59E0B"))
        c.rect(6, 11, 4, 2, hx("#D97706"))
        c.p(6, 7, hx("#FFFBEB"))

    def ic_starsugar(c):
        c.rect(7, 2, 2, 12, hx("#BAE6FD"))
        c.rect(2, 7, 12, 2, hx("#BAE6FD"))
        c.rect(5, 5, 6, 6, hx("#E0F2FE"))
        c.rect(6, 6, 4, 4, hx("#FFFFFF"))

    def ic_saltsnow(c):
        c.line(8, 2, 8, 13, hx("#E2E8F0"))
        c.line(2, 8, 13, 8, hx("#E2E8F0"))
        c.line(4, 4, 11, 11, hx("#CBD5E1"))
        c.line(11, 4, 4, 11, hx("#CBD5E1"))
        c.rect(7, 7, 2, 2, hx("#FFFFFF"))

    save_icon_16("top_honey", ic_honey)
    save_icon_16("top_starsugar", ic_starsugar)
    save_icon_16("top_saltsnow", ic_saltsnow)

    # Temperatures (pixel flame/drop gauges)
    def make_temp_fn(col_outer, col_inner, h_bars):
        def fn(c):
            c.rect(6, 2, 4, 9, hx("#CBD5E1"))
            c.rect(5, 10, 6, 4, col_outer)
            c.rect(7, 11 - h_bars, 2, h_bars, col_outer)
            c.rect(7, 11, 2, 2, col_inner)
        return fn

    save_icon_16("temp_low", make_temp_fn(hx("#38BDF8"), hx("#E0F2FE"), 3))
    save_icon_16("temp_mid", make_temp_fn(hx("#F59E0B"), hx("#FEF08A"), 6))
    save_icon_16("temp_high", make_temp_fn(hx("#EF4444"), hx("#FEF08A"), 9))

    # UI icons
    def ic_cup(c):
        c.rect(3, 5, 8, 6, hx("#FFFBEB"))
        c.rect(4, 4, 6, 2, hx("#D97706"))
        c.rect(11, 6, 2, 3, hx("#FFFBEB"))
        c.rect(2, 11, 11, 2, hx("#D4AF37"))
        c.p(5, 2, hx("#FDE68A"))
        c.p(8, 1, hx("#FDE68A"))

    def ic_book(c):
        c.rect(3, 3, 10, 10, hx("#92400E"))
        c.rect(4, 4, 4, 8, hx("#FEF3C7"))
        c.rect(9, 4, 3, 8, hx("#FDE68A"))

    def ic_note(c):
        c.rect(4, 2, 8, 12, hx("#FEF3C7"))
        c.rect(5, 4, 6, 1, hx("#92400E"))
        c.rect(5, 7, 6, 1, hx("#92400E"))
        c.rect(5, 10, 4, 1, hx("#B45309"))

    def ic_star(c):
        c.rect(7, 2, 2, 12, hx("#FDE047"))
        c.rect(2, 7, 12, 2, hx("#FDE047"))
        c.rect(5, 5, 6, 6, hx("#FEF9C3"))

    save_icon_16("ui_cup", ic_cup)
    save_icon_16("ui_book", ic_book)
    save_icon_16("ui_note", ic_note)
    save_icon_16("ui_star", ic_star)


def generate_app_icon():
    # Crisp 32x32 pixel-art master -> 1024x1024 NEAREST opaque RGB PNG
    c = PixCanvas(32, 32, hx("#140D20"))
    for y in range(32):
        for x in range(32):
            dist = math.hypot(x - 15.5, y - 16.0) / 22.0
            c.p(x, y, lerp_col(hx("#2B193D"), hx("#120A1E"), dist))

    # Golden pixel border
    c.rect_outline(2, 2, 28, 28, hx("#D4AF37"))
    c.rect_outline(3, 3, 26, 26, hx("#78350F"))

    # Crescent moon cleanly top-left
    c.ellipse(9, 8, 3, 3, hx("#FEF08A"))
    c.ellipse(11, 7, 3, 3, hx("#1F122D"))
    # Twinkling stars
    c.p(24, 7, hx("#FEF08A"))
    c.p(25, 11, hx("#93C5FD"))
    c.p(6, 15, hx("#FDE68A"))

    # Rising steam pixels
    for sx, sy, col in ((14, 14, hx("#86EFAC")), (15, 12, hx("#FDE68A")), (19, 14, hx("#86EFAC")), (18, 11, hx("#FEF08A"))):
        c.p(sx, sy, col)

    # Pixel teacup & glowing emerald-gold tea cleanly lower
    cup = PixCanvas(32, 32)
    cup.ellipse(15, 25, 9, 2, hx("#B45309"))
    cup.rect(8, 19, 14, 5, hx("#43254F"))
    cup.rect(9, 23, 12, 2, hx("#2B1733"))
    cup.rect(22, 19, 3, 4, hx("#D4AF37"))
    cup.rect(22, 20, 2, 2, hx("#1F122D"))
    cup.rect(9, 17, 12, 3, hx("#D4AF37"))
    cup.rect(10, 18, 10, 1, hx("#34D399"))
    cup.rect(14, 21, 2, 2, hx("#FDE68A"))
    cup.add_outline()
    for y in range(32):
        for x in range(32):
            if cup.g(x, y)[3] > 0:
                c.p(x, y, cup.g(x, y))

    up = c.img.convert("RGB").resize((1024, 1024), Image.Resampling.NEAREST)
    up.save(APP_ICON_PATH, "PNG")


def _notch_corners(c):
    w, h = c.w, c.h
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        c.px[x, y] = (0, 0, 0, 0)


def generate_ui_frames():
    # 1. 24x24 -> 48x48 9-slice panels (margin 12)
    def make_panel(name, out_c, border_c, groove_c, fill_c, rivet_c):
        c = PixCanvas(24, 24)
        c.rect(0, 0, 24, 24, out_c)
        c.rect(1, 1, 22, 22, border_c)
        c.rect(2, 2, 20, 20, groove_c)
        c.rect(3, 3, 18, 18, fill_c)
        # Ornate corner pixel rivets & inner bevel
        c.rect(2, 2, 2, 2, rivet_c)
        c.rect(20, 2, 2, 2, rivet_c)
        c.rect(2, 20, 2, 2, rivet_c)
        c.rect(20, 20, 2, 2, rivet_c)
        _notch_corners(c)
        c.save_scaled(os.path.join(UI_DIR, f"{name}.png"), 2)

    make_panel("panel_dark", hx("#0E0814"), hx("#D4AF37"), hx("#78350F"), hx("#180E1F", 240), hx("#FEF08A"))
    make_panel("panel_parchment", hx("#3B1F1B"), hx("#D4AF37"), hx("#B4843C"), hx("#FBF2D8", 255), hx("#FEF08A"))

    # 2. 16x16 -> 32x32 9-slice buttons (margin 8)
    def make_btn(name, border_c, body_c, hi_c, bevel_c, pressed=False):
        c = PixCanvas(16, 16)
        c.rect(0, 0, 16, 16, hx("#0E0814"))
        c.rect(1, 1, 14, 14, border_c)
        c.rect(2, 2, 12, 12, body_c)
        if pressed:
            c.line(2, 2, 13, 2, bevel_c)
            c.line(2, 13, 13, 13, hi_c)
        else:
            c.line(2, 2, 13, 2, hi_c)
            c.rect(2, 12, 12, 2, bevel_c)
        _notch_corners(c)
        c.save_scaled(os.path.join(UI_DIR, f"{name}.png"), 2)

    make_btn("btn_normal", hx("#D4AF37"), hx("#261626"), hx("#472942"), hx("#130914"), False)
    make_btn("btn_hover", hx("#FEF08A"), hx("#3D233D"), hx("#63395E"), hx("#1E1020"), False)
    make_btn("btn_pressed", hx("#F59E0B"), hx("#160C18"), hx("#341B36"), hx("#0B050D"), True)


def generate_endings():
    # 160x88 pixel-art illustrations for Endings A, B, C
    # --- Ending A: Rainy Mist Guardian (04:04) ---
    ea = PixCanvas(160, 88, hx("#160F1C"))
    for x in range(0, 160, 12):
        ea.rect(x, 0, 6, 88, hx("#1E1424"))
    # Window with thick moonlit mist
    ea.rect(42, 8, 76, 46, hx("#3B211A"))
    ea.rect_outline(42, 8, 76, 46, hx("#D4AF37"))
    for yy in range(10, 52):
        t = (yy - 10) / 42.0
        sc = lerp_col(hx("#0A132B"), hx("#283E63"), t)
        for xx in range(44, 116):
            ea.p(xx, yy, sc)
    ea.ellipse(98, 22, 6, 6, hx("#FEF08A"))
    ea.ellipse(101, 20, 5, 5, hx("#101B36"))
    # Swirling mist bands
    for my, mw, off in ((34, 42, 48), (40, 56, 45), (46, 64, 44)):
        ea.rect(off, my, mw, 3, hx("#93C5FD", 90))
    ea.rect(79, 10, 2, 42, hx("#4E2C22"))
    ea.rect(44, 30, 72, 2, hx("#4E2C22"))
    # Hanging lantern + glowing dither
    ea.rect(78, 0, 4, 5, hx("#D4AF37"))
    ea.rect(77, 5, 6, 3, hx("#FEF08A"))
    ea.dither_glow(80, 14, 36, hx("#FBBF24"), 0.30)
    # Wall clock frozen at 04:04 (right)
    ea.ellipse(134, 24, 9, 9, hx("#D4AF37"))
    ea.ellipse(134, 24, 7, 7, hx("#FEF9E7"))
    ea.line(134, 24, 138, 27, hx("#1E293B"))
    ea.line(134, 24, 137, 19, hx("#991B1B"))
    # Wooden counter + steaming brass kettle & cup
    ea.rect(0, 58, 160, 30, hx("#321A15"))
    ea.rect(0, 58, 160, 4, hx("#6B3E2E"))
    ea.rect(0, 62, 160, 2, hx("#D4AF37"))
    # Teacup + kettle silhouettes in warm glow
    ea.ellipse(62, 56, 8, 2, hx("#E2D6B5"))
    ea.rect(57, 49, 10, 7, hx("#FFFBEB"))
    ea.rect(58, 49, 8, 2, hx("#C2410C"))
    ea.ellipse(98, 52, 7, 6, hx("#B45309"))
    ea.rect(94, 44, 8, 3, hx("#F59E0B"))
    ea.line(91, 53, 86, 46, hx("#B45309"))
    for sy in (41, 36, 32):
        ea.rect(61 + (sy % 2), sy, 2, 2, hx("#FFFBEB", 140))
    ea.save_rgb(os.path.join(ENDING_DIR, "ending_a.png"))

    # --- Ending B: Door to 04:05 Dawn (Sunrise & Sparrows) ---
    eb = PixCanvas(160, 88, hx("#1A1020"))
    # Open doorway in center (x=46..114, y=6..64) showing golden sunrise!
    eb.rect(0, 0, 160, 88, hx("#2B1922"))
    eb.rect(42, 4, 76, 62, hx("#4E2C22"))
    eb.rect_outline(42, 4, 76, 62, hx("#D4AF37"))
    # Swung open wooden door left
    eb.rect(24, 6, 18, 60, hx("#3B2118"))
    eb.rect_outline(24, 6, 18, 60, hx("#B8893A"))
    # Radiant Bayer-dithered sunrise inside doorway
    for yy in range(8, 64):
        t = (yy - 8) / 56.0
        col = lerp_col(hx("#312E81"), hx("#FB923C"), t) if t < 0.55 else lerp_col(hx("#FB923C"), hx("#FEF08A"), (t - 0.55) / 0.45)
        for xx in range(46, 114):
            eb.p(xx, yy, col)
    # Rising sun on horizon
    eb.ellipse(80, 48, 16, 14, hx("#FEF08A"))
    eb.ellipse(80, 48, 11, 10, hx("#FFFBEB"))
    # Distant misty hill silhouette & tiny dawn sparrows
    eb.rect(46, 52, 68, 12, hx("#7C2D12", 160))
    for bx, by in ((66, 24), (74, 19), (92, 22)):
        eb.p(bx, by, hx("#1E1B4B"))
        eb.p(bx - 1, by - 1, hx("#1E1B4B"))
        eb.p(bx + 1, by - 1, hx("#1E1B4B"))
    # Sunbeams spilling onto foreground counter/floor
    for yy in range(64, 88):
        spread = (yy - 64) * 0.9
        for xx in range(int(44 - spread), int(116 + spread)):
            if 0 <= xx < 160 and (BAYER4[yy & 3][xx & 3] < 10):
                eb.p(xx, yy, hx("#FDE68A", 110))
    # Foreground counter edge + sunlit teacup
    eb.rect(0, 64, 160, 4, hx("#784836"))
    eb.rect(0, 68, 160, 20, hx("#43251D"))
    eb.ellipse(126, 65, 9, 2, hx("#FFFBEB"))
    eb.rect(120, 57, 12, 8, hx("#FFFBEB"))
    eb.rect(121, 57, 10, 2, hx("#F59E0B"))
    eb.dither_glow(80, 46, 55, hx("#FEF08A"), 0.25)
    eb.save_rgb(os.path.join(ENDING_DIR, "ending_b.png"))

    # --- Ending C: Whimsical Midnight Alchemy Teahouse ---
    ec = PixCanvas(160, 88, hx("#190E24"))
    for x in range(0, 160, 14):
        ec.rect(x, 0, 7, 88, hx("#241533"))
    # Festive pennant bunting banners across top
    bcols = [hx("#F43F5E"), hx("#FACC15"), hx("#34D399"), hx("#38BDF8"), hx("#A78BFA")]
    for idx_b, bx in enumerate(range(8, 152, 12)):
        by = 6 + int(math.sin(bx / 24.0) * 3)
        bc = bcols[idx_b % len(bcols)]
        ec.rect(bx, by, 7, 3, bc)
        ec.rect(bx + 1, by + 3, 5, 2, bc)
        ec.p(bx + 3, by + 5, bc)
    # Counter with 3 glowing whimsical potion-teapots!
    ec.rect(0, 56, 160, 32, hx("#321A15"))
    ec.rect(0, 56, 160, 4, hx("#6B3E2E"))
    ec.rect(0, 60, 160, 2, hx("#D4AF37"))
    pots = [(38, hx("#34D399"), hx("#A7F3D0")), (80, hx("#A78BFA"), hx("#DDD6FE")), (122, hx("#FBBF24"), hx("#FEF08A"))]
    for px0, pcol, phi in pots:
        ec.ellipse(px0, 48, 10, 9, OUTLINE)
        ec.ellipse(px0, 48, 9, 8, pcol)
        ec.rect(px0 - 4, 44, 3, 4, phi)
        ec.rect(px0 - 3, 37, 6, 4, hx("#D4AF37"))
        ec.line(px0 - 9, 49, px0 - 14, 42, pcol)
        ec.rect(px0 + 9, 44, 4, 6, hx("#D4AF37"))
        ec.dither_glow(px0, 46, 22, pcol, 0.30)
        # Floating star bubbles above each pot
        for sx, sy in ((px0 - 4, 28), (px0 + 3, 22), (px0 - 1, 16)):
            ec.rect(sx, sy, 2, 2, phi)
    ec.save_rgb(os.path.join(ENDING_DIR, "ending_c.png"))


def main():
    os.makedirs(GUEST_DIR, exist_ok=True)
    os.makedirs(ICON_DIR, exist_ok=True)
    os.makedirs(UI_DIR, exist_ok=True)
    os.makedirs(ENDING_DIR, exist_ok=True)
    generate_bg_teahouse()
    generate_fg_counter()
    generate_bg_title()
    generate_props()
    for gid in ("domino", "eve", "gear", "bella", "noah", "sera"):
        for expr in ("neutral", "happy", "weird"):
            draw_guest_portrait(gid, expr)
    generate_icons()
    generate_ui_frames()
    generate_endings()
    generate_app_icon()
    print("PIXEL_ART_GENERATED_OK")


if __name__ == "__main__":
    main()
