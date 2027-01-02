"""Draws the badge medals in assets/badges/: struck metal with glass enamel, lit like a product photo.

Each medal is a height map (reeded rim, sunray field, raised emblem). Its slopes reflect a made-up photo studio, which
is what makes it read as metal. Run from app/ after changing a medal:  python3 tool/make_badges.py
Needs numpy, scipy and Pillow. Emblem shapes come from Flutter's Material Icons (Apache 2.0) and Poppins (SIL OFL).
"""
import os
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import binary_fill_holes, distance_transform_edt, gaussian_filter, shift

OUT = 384  # The largest use is 112 dp on a 3x phone.
N = OUT * 3
ICONS = os.path.expanduser('~/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
POPPINS = 'assets/fonts/Poppins-Bold.ttf'

GOLD, SILVER, ROSE, BRONZE = (1.0, .74, .32), (.91, .92, .95), (.98, .66, .54), (.86, .53, .30)
STAR, PENCIL, HEART, FLAME, GAMEPAD = 0xf01d4, 0xe21a, 0xe25b, 0xe6e3, 0xe5e8

# file name: metal, enamel (None: bare metal), emblem, number cut into it and filled with dark enamel
MEDALS = {
    'founding_member': (GOLD, None, STAR, None),
    'first_post': (SILVER, (.01, .30, .17), PENCIL, None),
    'liked_post': (ROSE, (.50, .01, .09), HEART, None),
    'streak_7': (BRONZE, (.07, .09, .22), FLAME, '7'),
    'streak_30': (GOLD, (.42, .01, .02), FLAME, '30'),
    'games_10': (SILVER, (.17, .05, .46), GAMEPAD, None),
}

Y, X = np.mgrid[0:N, 0:N] / (N / 2) - 1
X, Y = X * 1.03, Y * 1.03
R, A = np.hypot(X, Y), np.arctan2(Y, X)
PX = 2.06 / N  # One pixel, in medal radii.


def step(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def glyph(font, text, size, dy=0.0):
    image = Image.new('L', (N, N))
    draw = ImageDraw.Draw(image)
    face = ImageFont.truetype(font, int(size / PX))
    l, t, r, b = draw.textbbox((0, 0), text, font=face)
    draw.text(((N - l - r) / 2, (N - t - b) / 2 + dy / PX), text, font=face, fill=255)
    return np.asarray(image) > 127


def domed(mask, width, height):
    """A raised shape with rounded shoulders, as struck metal has."""
    d = np.clip(distance_transform_edt(mask) * PX / width, 0, 1)
    return height * np.sqrt(1 - (1 - d) ** 2)


def laurel():
    mask = np.zeros((N, N), bool)
    for side in (-1, 1):
        for i in range(9):
            a = np.pi / 2 - side * (.24 + i * .27)
            for r, turn in ((.575, .55), (.665, -.45)):
                cx, cy, along = r * np.cos(a), r * np.sin(a), a - side * (np.pi / 2 + turn)
                u = (X - cx) * np.cos(along) + (Y - cy) * np.sin(along)
                v = -(X - cx) * np.sin(along) + (Y - cy) * np.cos(along)
                mask |= (np.abs(v) < .036 * (1 - (u / .088) ** 2)) & (np.abs(u) < .088)
    return mask


def studio(nx, ny, nz):
    """Light reflected by a polished surface facing (nx, ny, nz): a big soft box above left, a strip right, dark floor."""
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    sky = .07 + .50 * step(-.8, .9, -ry - .35 * rx)
    box = 1.75 * step(.25, .62, -ry * .75 - rx * .6) * step(-.25, .2, rz)
    strip = .75 * step(.60, .76, rx) * step(.98, .84, rx) * step(.75, .2, np.abs(ry))
    bounce = .30 * step(.55, .95, ry)
    horizon = -.20 * np.exp(-((ry - .22) / .16) ** 2)
    return np.clip(sky + box + strip + bounce + horizon, .02, None)


def render(name):
    metal, enamel, icon, number = MEDALS[name]
    rng = np.random.default_rng(7)
    digits = np.zeros((N, N), bool)
    metal = np.array(metal)

    size = {STAR: 1.06, PENCIL: 1.12, HEART: 1.16, FLAME: 1.40, GAMEPAD: 1.26}[icon]
    emblem = glyph(ICONS, chr(icon), size, {HEART: .04, FLAME: -.03}.get(icon, 0))
    if icon == FLAME:
        emblem = binary_fill_holes(emblem)
    width, rise = {HEART: (.36, .17), FLAME: (.20, .11), PENCIL: (.09, .085)}.get(icon, (.10, .085))
    relief = domed(emblem, width, rise)
    if icon == STAR:  # Faceted to a point, as on a real star medal.
        relief = np.clip(distance_transform_edt(emblem) * PX * .62, 0, .12)
        leaves = laurel()
        relief, emblem = np.maximum(relief, domed(leaves, .034, .032)), emblem | leaves
    if number:
        digits = glyph(POPPINS, number, .62 if len(number) == 1 else .50, .15)
        relief = relief - .045 * gaussian_filter(digits.astype(float), 2.5)

    field = .80
    rim = .085 * np.sqrt(np.clip(1 - ((R - .895) / .095) ** 2, 0, 1))  # The round outer rim
    reeds = .010 * np.cos(A * 90) * step(.915, .94, R) * step(.99, .97, R)
    cord = .016 * np.abs(np.cos(A * 48)) * np.sqrt(np.clip(1 - ((R - .775) / .022) ** 2, 0, 1))  # A fine beaded ring
    rays = .0035 * np.cos(A * 60) * step(.05, .3, R) * step(field, field - .05, R)
    height = gaussian_filter(rim + reeds + cord, 1.6)
    grain = gaussian_filter(rng.standard_normal((N, N)), 1.4) * (.0011 if enamel is None else .0003)
    wear = gaussian_filter(rng.standard_normal((N, N)), (1, 26)) * .0009  # Hairline polishing marks
    top = gaussian_filter(relief, 2.2)
    surface = height + top + wear * (~emblem) + (rays + grain) * (~emblem) * (R < field)

    def normals(h):
        gy, gx = np.gradient(h, PX)
        # The whole medal bulges slightly, so no flat area reflects one dead tone.
        gx, gy = -gx * 1.25 + X * .22, -gy * 1.25 + Y * .22
        n = np.sqrt(gx * gx + gy * gy + 1)
        return gx / n, gy / n, 1 / n

    nx, ny, nz = normals(surface)
    light = studio(nx, ny, nz)
    # Crevices hold shadow and a little dark patina; the emblem casts a soft shadow away from the light.
    low = gaussian_filter(surface, 9) - surface
    crevice = np.clip(1 - 16 * np.clip(low, 0, None), .30, 1)
    cast = np.clip(gaussian_filter(shift(emblem.astype(float), (.030 / PX, .022 / PX), order=1), 9) - emblem, 0, 1)
    rim_cast = step(.68, .79, R) * step(-.2, .9, -(X * .6 + Y * .8) / np.maximum(R, .01))
    shade = crevice * (1 - .88 * gaussian_filter(digits.astype(float), 1.5)) * (1 - .55 * cast) * (1 - .35 * rim_cast * (R < field))

    # Metal tints its own reflections; the brightest go towards white.
    tone = (light * shade)[..., None]
    colour = metal ** (1.0 + .9 * np.clip(1 - tone, 0, 1)) * tone
    colour += np.clip(tone - .95, 0, None) * .55 * (1 - metal)

    if enamel is not None:
        glass = step(.755, .748, R) * (1 - gaussian_filter(emblem.astype(float), .8))
        # The struck rays show through the glass, which pools darker at the edges and has its own clean shine.
        under = .55 + .75 * np.clip(studio(*normals(rays * 3.2)) - .25, 0, 1.3)
        pool = 1 - .45 * step(.45, .75, R)
        gx, gy, gz = normals(gaussian_filter(height, 14))
        shine = .01 + .30 * step(.1, .9, -(X * .55 + Y * .8)) * step(.75, .55, R)
        edge = np.clip(studio(gx, gy, gz) - .9, 0, 1) * .25
        body = np.array(enamel)[None, None] * (under * pool * (1 - .7 * cast) * .85)[..., None]
        glassy = body + (shine * .35 + edge)[..., None] * (1 - .4 * cast)[..., None]
        colour = colour * (1 - glass[..., None]) + glassy * glass[..., None]

    colour = np.clip(colour, 0, None)
    colour = colour * (1 + colour / 4.5) / (1 + colour * .62)  # Camera-like roll-off of the highlights
    alpha = step(.992, .982, R)
    rgba = np.dstack([np.clip(colour, 0, 1) ** (1 / 2.2) * alpha[..., None], alpha])
    small = np.asarray(Image.fromarray((rgba * 255).astype('uint8')).resize((OUT, OUT), Image.Resampling.BOX), float)
    small[..., :3] = np.where(small[..., 3:] > 0, small[..., :3] * 255 / np.maximum(small[..., 3:], 1), 0)
    Image.fromarray(np.clip(small, 0, 255).astype('uint8')).save(f'assets/badges/{name}.webp', quality=88, method=6)


if __name__ == '__main__':
    os.makedirs('assets/badges', exist_ok=True)
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(render, MEDALS))
