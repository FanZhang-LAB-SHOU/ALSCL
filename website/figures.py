"""Smaller copies of the figures. The pages show them, and each links to the original file."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import io

from PIL import Image
import shrink_figures

# A figure is at most 756 CSS pixels wide in a window of more than 930, and at most
# 844 in a narrower one. The wider copy is for the narrower window and for screens
# with more than one pixel per CSS pixel.
WIDTHS = (800, 1200)
# A change of the method makes the saved copies out of date.
METHOD = b''.join(Path(module).read_bytes() for module in (__file__, shrink_figures.__file__))


def smaller_copy(path, width):
    """A lossless WebP copy, with 256 colors if no more than 1 pixel in 1,000 changes visibly."""
    with Image.open(path) as source:
        image = source.convert('RGB')
    image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.LANCZOS)
    small, visible = shrink_figures.reduce_colors(image, refine=1)
    data = io.BytesIO()
    (small.convert('RGB') if visible <= .001 else image).save(data, 'WEBP', lossless=True, quality=60, method=4)
    return data.getvalue()


def make_copies(folder, out, saved):
    """Write the copies of all PNG figures of a folder; return their names and content versions.

    The folder `saved` keeps the copies between builds, without those of earlier figures.
    """
    saved.mkdir(parents=True, exist_ok=True)
    used = set()

    def copies(path):
        name, source, made = path.relative_to(folder), path.read_bytes(), []
        for width in WIDTHS:
            kept = saved / f'{hashlib.sha256(METHOD + source).hexdigest()[:24]}-{width}.webp'
            if not kept.exists():
                part = kept.with_suffix('.part')
                part.write_bytes(smaller_copy(path, width))
                part.replace(kept)
            used.add(kept)
            contents, target = kept.read_bytes(), name.with_name(f'{name.stem}-{width}.webp')
            (out / target).write_bytes(contents)
            made.append((target.as_posix(), width, hashlib.sha256(contents).hexdigest()[:12]))
        return name.as_posix(), made

    with ThreadPoolExecutor(4) as pool:
        made = dict(pool.map(copies, sorted(folder.rglob('*.png'))))
    for old in set(saved.iterdir()) - used:
        old.unlink()
    return made


def small_logo(path, size=132):
    """The logo at three times its size on the page, as a PNG with 256 colors."""
    data = io.BytesIO()
    with Image.open(path) as source:
        image = source.convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    image.quantize(256, method=Image.Quantize.FASTOCTREE).save(data, 'PNG', optimize=True)
    return data.getvalue()
