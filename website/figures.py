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
    # Different articles can contain byte-identical PNGs. Give each cache
    # key a single worker, including the first build with an empty cache.
    groups = {}
    for path in sorted(folder.rglob('*.png')):
        key = hashlib.sha256(METHOD + path.read_bytes()).hexdigest()[:24]
        groups.setdefault(key, []).append(path.relative_to(folder))

    def copies(group):
        key, names = group
        made = {name.as_posix(): [] for name in names}
        for width in WIDTHS:
            kept = saved / f'{key}-{width}.webp'
            if not kept.exists():
                part = kept.with_suffix('.part')
                part.write_bytes(smaller_copy(folder / names[0], width))
                part.replace(kept)
            contents = kept.read_bytes()
            version = hashlib.sha256(contents).hexdigest()[:12]
            for name in names:
                target = name.with_name(f'{name.stem}-{width}.webp')
                (out / target).write_bytes(contents)
                made[name.as_posix()].append((target.as_posix(), width, version))
        return made

    made = {}
    with ThreadPoolExecutor(4) as pool:
        for group in pool.map(copies, groups.items()):
            made.update(group)
    used = {saved / f'{key}-{width}.webp' for key in groups for width in WIDTHS}
    for old in set(saved.glob('*.webp')) - used:
        old.unlink()
    return made


def small_logo(path, size=132):
    """The logo at three times its size on the page, as a PNG with 256 colors."""
    data = io.BytesIO()
    with Image.open(path) as source:
        image = source.convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    image.quantize(256, method=Image.Quantize.FASTOCTREE).save(data, 'PNG', optimize=True)
    return data.getvalue()
