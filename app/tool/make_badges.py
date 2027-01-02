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
SMALL = 192  # The numbered level medals, shown at 44 dp or less.
N = OUT * 3
ICONS = os.path.expanduser('~/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
POPPINS = 'assets/fonts/Poppins-Bold.ttf'

GOLD, NAVY = np.array((1.0, .83, .60)), np.array((.012, .035, .16))
STAR, PENCIL, HEART, FLAME, GAMEPAD = 0xf01d4, 0xe21a, 0xe25b, 0xe6e3, 0xe5e8

HANDSHAKE = 0xf06be

# file name: metal of the rim, colour of the emblem, emblem (an icon, a level's number or a shape below), number cut into the emblem
MEDALS = {
    'founding_member': (GOLD, (.20, .50, 1.0), STAR, None),
    'first_post': (GOLD, (.12, .85, .50), PENCIL, None),
    'liked_post': (GOLD, (1.0, .26, .48), HEART, None),
    'streak_7': (GOLD, (1.0, .30, .07), FLAME, '7'),
    'streak_30': (GOLD, (1.0, .16, .14), FLAME, '30'),
    'games_10': (GOLD, (.60, .36, 1.0), GAMEPAD, None),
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


def polygon(*points):
    image = Image.new('L', (N, N))
    ImageDraw.Draw(image).polygon([((x / 1.03 + 1) * N / 2, (y / 1.03 + 1) * N / 2) for x, y in points], fill=255)
    return np.asarray(image) > 127


def block(left, top, right, bottom):
    return polygon((left, top), (right, top), (right, bottom), (left, bottom))


def windows(left, top, right, bottom, across, down):
    """An even grid of windows, each 60% of its cell."""
    w, h = (right - left) / across, (bottom - top) / down
    return np.any([block(left + (i + .2) * w, top + (j + .2) * h, left + (i + .8) * w, top + (j + .8) * h)
                   for i in range(across) for j in range(down)], axis=0)


# Each shape gives its relief, and what is cut into it: windows, doors and the lines between fingers.
def handshake():
    hands = glyph(ICONS, chr(HANDSHAKE), 1.2)
    reach = .05 / PX
    solid = distance_transform_edt(distance_transform_edt(~hands) < reach) >= reach
    return domed(solid, .16, .11), solid & ~hands


def house():
    walls, roof = block(-.33, -.08, .33, .40), polygon((-.50, .0), (0, -.46), (.50, .0), (.42, .07), (0, -.31), (-.42, .07))
    gable, chimney = polygon((-.33, -.05), (0, -.34), (.33, -.05)), block(.20, -.42, .32, -.12)
    relief = np.maximum(domed(walls | gable, .05, .05), np.maximum(domed(roof, .05, .10), domed(chimney, .04, .06)))
    return relief, block(-.085, .12, .085, .40) | windows(-.31, .03, -.11, .23, 1, 1) | windows(.11, .03, .31, .23, 1, 1)


def flats():
    return domed(block(-.28, -.46, .28, .42), .05, .09), windows(-.25, -.42, .25, .20, 3, 4) | block(-.07, .24, .07, .42)


def city():
    relief = np.max([domed(block(-.47, -.12, -.17, .40), .05, .06), domed(block(.17, -.24, .47, .40), .05, .06),
                     domed(block(-.17, -.50, .17, .40), .05, .10)], axis=0)
    return relief, windows(-.44, -.08, -.20, .36, 2, 4) | windows(.20, -.20, .44, .36, 2, 5) | windows(-.14, -.46, .14, .36, 2, 7)


def skyscraper():
    tiers = [(.025, -.64, .03), (.10, -.50, .05), (.19, -.36, .07), (.28, -.10, .09)]
    relief = np.max([domed(block(-half, top, half, .44), .04, rise) for half, top, rise in tiers], axis=0)
    return relief, windows(-.16, -.32, .16, -.12, 3, 2) | windows(-.25, -.05, .25, .40, 5, 5)


def diamond():
    top, girdle, base = -.36, -.12, .46
    crown = [(-.28, top), (0, top), (.28, top)]
    waist = [(-.50, girdle), (-.17, girdle), (.17, girdle), (.50, girdle)]
    facets = [(waist[0], crown[0], waist[1]), (crown[0], crown[1], waist[1]), (crown[1], waist[1], waist[2]),
              (crown[1], crown[2], waist[2]), (crown[2], waist[2], waist[3])]
    facets += [(waist[i], waist[i + 1], (0, base)) for i in range(3)]
    # Each facet is a flat plane leaning its own way, so each catches the light differently.
    leans = [(.5, .3), (.1, .7), (-.1, -.2), (-.4, .6), (-.6, .1), (.6, -.2), (.05, .25), (-.5, -.45)]
    relief = np.zeros((N, N))
    for facet, (lx, ly) in zip(facets, leans):
        cx, cy = np.mean(facet, axis=0)
        relief = np.where(polygon(*facet), .11 + .45 * (lx * (X - cx) + ly * (Y - cy)), relief)
    return relief, np.zeros((N, N), bool)


# Each level's metal and emblem: Naya Saathi emerald, then bronze, silver, gold, platinum violet, diamond cyan.
LEVELS = [
    ((.22, .80, .52), handshake), ((.84, .45, .22), house), ((.91, .92, .95), flats),
    ((1.0, .60, .10), city), ((.68, .52, 1.0), skyscraper), ((.40, .88, 1.0), diamond),
]
for level, (metal, icon) in enumerate(LEVELS, 1):
    MEDALS[f'level_{level}'] = (np.array(metal), metal, icon, None)
    MEDALS[f'level_{level}_number'] = (np.array(metal), metal, str(level), None)


def studio(nx, ny, nz):
    """Light reflected by a polished surface facing (nx, ny, nz): a big soft box above left, a strip right, dark floor."""
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    sky = .07 + .50 * step(-.8, .9, -ry - .35 * rx)
    box = 1.75 * step(.25, .62, -ry * .75 - rx * .6) * step(-.25, .2, rz)
    strip = .75 * step(.60, .76, rx) * step(.98, .84, rx) * step(.75, .2, np.abs(ry))
    bounce = .30 * step(.55, .95, ry)
    horizon = -.20 * np.exp(-((ry - .22) / .16) ** 2)
    return 1.15 * np.clip(sky + box + strip + bounce + horizon, .02, None)


def render(name):
    rim_metal, tint, icon, number = MEDALS[name]
    rng = np.random.default_rng(7)
    cut = np.zeros((N, N), bool)

    if callable(icon):
        relief, cut = icon()
        emblem = relief > 0
    elif isinstance(icon, str):
        emblem = glyph(POPPINS, icon, 1.25)
        relief = domed(emblem, .10, .085)
    else:
        size = {STAR: 1.06, PENCIL: 1.12, HEART: 1.16, FLAME: 1.40, GAMEPAD: 1.26}[icon]
        emblem = glyph(ICONS, chr(icon), size, {HEART: .04, FLAME: -.03}.get(icon, 0))
        if icon == FLAME:
            emblem = binary_fill_holes(emblem)
        width, rise = {HEART: (.36, .17), FLAME: (.20, .11), PENCIL: (.09, .085)}.get(icon, (.10, .085))
        relief = domed(emblem, width, rise)
    tinted = gaussian_filter(emblem.astype(float), 1.8)[..., None]
    metal = rim_metal * (1 - tinted) + np.array(tint) * tinted
    if icon == STAR:  # Faceted to a point, as on a real star medal.
        relief = np.clip(distance_transform_edt(emblem) * PX * .62, 0, .12)
        leaves = laurel()
        relief, emblem = np.maximum(relief, domed(leaves, .034, .032)), emblem | leaves
    if number:
        cut = glyph(POPPINS, number, .62 if len(number) == 1 else .50, .15)
    relief = relief - .045 * gaussian_filter(cut.astype(float), 2.5)

    field = .80
    rim = .085 * np.sqrt(np.clip(1 - ((R - .895) / .095) ** 2, 0, 1))  # The round outer rim
    reeds = .010 * np.cos(A * 90) * step(.915, .94, R) * step(.99, .97, R)
    cord = .016 * np.abs(np.cos(A * 48)) * np.sqrt(np.clip(1 - ((R - .775) / .022) ** 2, 0, 1))  # A fine beaded ring
    rays = .0035 * np.cos(A * 60) * step(.05, .3, R) * step(field, field - .05, R)
    height = gaussian_filter(rim + reeds + cord, 1.6)
    grain = gaussian_filter(rng.standard_normal((N, N)), 1.4) * .0003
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
    shade = crevice * (1 - .88 * gaussian_filter(cut.astype(float), 1.5)) * (1 - .55 * cast) * (1 - .35 * rim_cast * (R < field))

    # Metal tints its own reflections; the brightest go towards white.
    tone = (light * shade)[..., None]
    colour = metal ** (1.0 + .9 * np.clip(1 - tone, 0, 1)) * tone
    colour += np.clip(tone - .95, 0, None) * .55 * (1 - metal)

    glass = step(.755, .748, R) * (1 - gaussian_filter(emblem.astype(float), 1.8))
    # The struck rays show through the glass, which pools darker at the edges and has its own clean shine.
    under = .55 + .75 * np.clip(studio(*normals(rays * 3.2)) - .25, 0, 1.3)
    pool = 1 - .45 * step(.45, .75, R)
    gx, gy, gz = normals(gaussian_filter(height, 14))
    shine = .01 + .30 * step(.1, .9, -(X * .55 + Y * .8)) * step(.75, .55, R)
    edge = np.clip(studio(gx, gy, gz) - .9, 0, 1) * .25
    body = NAVY * (under * pool * (1 - .7 * cast) * .85)[..., None]
    glassy = body + (shine * .35 + edge)[..., None] * (1 - .4 * cast)[..., None]
    colour = colour * (1 - glass[..., None]) + glassy * glass[..., None]

    colour = np.clip(colour, 0, None)
    colour = colour * (1 + colour / 4.5) / (1 + colour * .62)  # Camera-like roll-off of the highlights
    alpha = step(.992, .982, R)
    rgba = np.dstack([np.clip(colour, 0, 1) ** (1 / 2.2) * alpha[..., None], alpha])
    out = SMALL if isinstance(icon, str) else OUT
    small = np.asarray(Image.fromarray((rgba * 255).astype('uint8')).resize((out, out), Image.Resampling.BOX), float)
    small[..., :3] = np.where(small[..., 3:] > 0, small[..., :3] * 255 / np.maximum(small[..., 3:], 1), 0)
    Image.fromarray(np.clip(small, 0, 255).astype('uint8')).save(f'assets/badges/{name}.webp', quality=88, method=6)


if __name__ == '__main__':
    os.makedirs('assets/badges', exist_ok=True)
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(render, MEDALS))
