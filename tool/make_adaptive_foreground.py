# -*- coding: utf-8 -*-
"""Build the Android adaptive-icon foreground from the Android app icon.

Android does not show an adaptive icon as drawn. It hands the launcher two
layers and lets it mask them to whatever shape the device prefers — circle,
squircle, teardrop — and only the middle 66% survives every mask. On top of
that, the ic_launcher.xml flutter_launcher_icons generates insets the
foreground another 16% a side, so the drawable only ever covers 68% of the
canvas.

Handing the artwork over full-bleed therefore does two wrong things at once:
the corners of the gift box land exactly where the circular mask cuts, and the
16% inset shrinks what is left until the box is swimming in empty plate.

So the artwork is cropped to what it actually draws, squared up, and placed to
fill 88% of the foreground layer. After the inset that lands at ~60% of the
adaptive canvas: comfortably inside the safe zone, and large enough to read.

The crop keeps the artwork's own background rather than cutting it out. The
edges here are dithered pixel art and thresholding them into alpha leaves a
halo; keeping the block opaque avoids that, and the seam cannot be seen because
the background plate is set to the same colour this reads off the artwork.

    python tool/make_adaptive_foreground.py

Then `dart run flutter_launcher_icons`.
"""
from collections import Counter

from PIL import Image

SOURCE = 'giftboxicon/androidappicon.png'
TARGET = 'giftboxicon/adaptive_foreground.png'
CANVAS = 1024

# 88% of the layer, which the 16% inset turns into ~60% of the adaptive canvas.
FILL = 0.88

# How far a pixel may sit from the background colour and still count as
# background. The artwork's plate is faintly dithered, so an exact match would
# find "content" in the corners.
TOLERANCE = 24


def background_of(image):
    """The colour the artwork sits on, read from a band around its edge."""
    width, height = image.size
    band = max(8, width // 20)
    seen = Counter()
    pixels = image.load()

    for y in list(range(band)) + list(range(height - band, height)):
        for x in range(width):
            seen[pixels[x, y]] += 1
    for x in list(range(band)) + list(range(width - band, width)):
        for y in range(height):
            seen[pixels[x, y]] += 1

    return seen.most_common(1)[0][0]


def content_box(image, background):
    """The rectangle the artwork actually draws in."""
    width, height = image.size
    pixels = image.load()

    def is_background(colour):
        return sum(abs(colour[i] - background[i]) for i in range(3)) < TOLERANCE

    left, right, top, bottom = width, -1, height, -1
    for y in range(height):
        for x in range(width):
            if is_background(pixels[x, y]):
                continue
            if x < left:
                left = x
            if x > right:
                right = x
            if y < top:
                top = y
            if y > bottom:
                bottom = y

    if right < 0:
        raise SystemExit('%s is a single flat colour' % SOURCE)
    return left, top, right, bottom


def main():
    source = Image.open(SOURCE).convert('RGB')
    width, height = source.size

    background = background_of(source)
    left, top, right, bottom = content_box(source, background)

    # Square the crop around the middle of the artwork, so the block sits
    # symmetrically once the launcher masks it into a circle.
    centre_x = (left + right) // 2
    centre_y = (top + bottom) // 2
    side = max(right - left, bottom - top) + 1

    half = side // 2
    box_left = max(0, min(centre_x - half, width - side))
    box_top = max(0, min(centre_y - half, height - side))
    block = source.crop((box_left, box_top, box_left + side, box_top + side))

    filled = int(CANVAS * FILL)
    block = block.resize((filled, filled), Image.LANCZOS)

    # Transparent, but not transparent *black*. Every scaler between here and
    # a launcher interpolates the colour channels alongside the alpha, and a
    # hard edge from the artwork to (0,0,0,0) drags the edge pixels toward
    # black — a dark fringe around the icon that only appears once it has been
    # resized, which is to say never on this machine and always on a phone.
    # Filling the invisible part with the artwork's own colour means the
    # interpolation has nothing to travel to.
    canvas = Image.new('RGBA', (CANVAS, CANVAS), background + (0,))
    offset = (CANVAS - filled) // 2
    canvas.paste(block, (offset, offset))
    canvas.save(TARGET)

    print('kaynak      : %s  %sx%s' % (SOURCE, width, height))
    print('zemin rengi : #%02X%02X%02X' % background)
    print('icerik      : x %s-%s  y %s-%s' % (left, right, top, bottom))
    print('kare kirpma : %s piksel, %s,%s konumundan' % (side, box_left, box_top))
    print('yazildi     : %s  %sx%s, icerik %%%.0f' % (
        TARGET, CANVAS, CANVAS, FILL * 100))
    print()
    print('pubspec.yaml -> adaptive_icon_background degeri #%02X%02X%02X olmali'
          % background)


if __name__ == '__main__':
    main()
