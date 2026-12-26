#!/usr/bin/env python3
"""Save PNG figures with at most 256 colors, which makes them about 60% smaller.

    python3 scripts/shrink_figures.py docs/figures/manual/*.png

The size in pixels and the resolution stay the same. A figure is left as it is
when more than 1 pixel in 1,000 would change visibly (by more than 16 of 255
levels in a channel), or when the result is not smaller. Needs Pillow.
"""
from pathlib import Path
import io
import sys

from PIL import Image, ImageChops


def reduce_colors(image, refine=0):
    """The image with at most 256 colors, and the share of its pixels that change visibly.

    `refine` is the kmeans argument of Pillow, which moves the 256 colors closer to those of the image.
    """
    small = image.quantize(256, method=Image.Quantize.MEDIANCUT, kmeans=refine, dither=Image.Dither.NONE)
    changed = Image.new('L', image.size)
    for band in ImageChops.difference(image, small.convert('RGB')).split():
        changed = ImageChops.lighter(changed, band)
    return small, sum(changed.histogram()[17:]) / (image.width * image.height)


def shrink(path):
    with Image.open(path) as source:
        if source.mode == 'P':
            return
        dpi, image = source.info.get('dpi'), source.convert('RGB')
    small, visible = reduce_colors(image)
    data = io.BytesIO()
    small.save(data, 'PNG', optimize=True, **({'dpi': dpi} if dpi else {}))
    if visible > .001:
        print(f'{path}: kept, {visible:.2%} of the pixels would change visibly')
    elif data.tell() < path.stat().st_size:
        path.write_bytes(data.getvalue())


if __name__ == '__main__':
    for name in sys.argv[1:]:
        shrink(Path(name))
