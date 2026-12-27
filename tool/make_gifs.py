"""Turns the frames of tool/record_examples.dart into media/<design>.gif.

Needs Pillow and NumPy: pip install pillow numpy
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

FRAME_MS = 50
FRAMES = Path("build/record")
MEDIA = Path("media")

# The colour that means "as it was".
SAME = 255


def changes(before, frame):
    """What is new in a frame, in colours of its own; the rest shows through.

    A gradient needs most of the 256 colours, so they are not shared by the film.
    """
    pixels = np.asarray(frame)
    new = np.ones(pixels.shape[:2], bool)
    if before is not None:
        new = (pixels != np.asarray(before)).any(axis=2)
    strip = Image.fromarray(pixels[new][None])
    strip = strip.quantize(SAME, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    indexes = np.full(new.shape, SAME, np.uint8)
    indexes[new] = np.asarray(strip)[0]
    out = Image.fromarray(indexes, "P")
    out.putpalette(strip.getpalette()[: SAME * 3] + [0] * 3)
    return out


def make(folder):
    frames = [Image.open(path).convert("RGB") for path in sorted(folder.glob("*.png"))]
    if not frames:
        sys.exit(f"No frames in {folder}: run the recorder first.")
    # The same frame again is a longer frame.
    kept, times = [], []
    for frame in frames:
        if kept and frame.tobytes() == kept[-1].tobytes():
            times[-1] += FRAME_MS
        else:
            kept.append(frame)
            times.append(FRAME_MS)
    drawn = [changes(None, kept[0]), *map(changes, kept, kept[1:])]
    MEDIA.mkdir(exist_ok=True)
    out = MEDIA / f"{folder.name}.gif"
    drawn[0].save(
        out,
        save_all=True,
        append_images=drawn[1:],
        duration=times,
        loop=0,
        optimize=False,
        disposal=1,
        transparency=SAME,
    )
    print(f"{out}: {len(kept)} frames, {out.stat().st_size / 1e6:.1f} MB")


names = sys.argv[1:] or [path.name for path in sorted(FRAMES.iterdir()) if path.is_dir()]
for name in names:
    make(FRAMES / name)
