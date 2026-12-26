"""Screen 60 fps RGB samples in sliding seconds. See WCAG 2.2 SC 2.3.1.

The project estimates a 10 degree field as a circle of radius 18 samples.
Count a pixel even if its four flashes are out of phase with its neighbours.
This is a regression screen, not a measurement of the cabinet or certification.
"""
from pathlib import Path
import sys

import numpy as np


def field(mask):
    """Largest count in a circular field, including fields crossing the apron edge."""
    if not mask.any():
        return 0
    radius = 18
    padded = np.pad(mask, radius)
    rows = np.pad(padded.cumsum(axis=1, dtype=np.int32), ((0, 0), (1, 0)))
    total = np.zeros(mask.shape, dtype=np.int32)
    area = 0
    for y in range(2 * radius + 1):
        half = int((radius**2 - (y - radius)**2)**0.5)
        span = rows[y:y + mask.shape[0]]
        total += span[:, radius+half+1:radius+half+1+mask.shape[1]] - span[:, radius-half:radius-half+mask.shape[1]]
        area += 2 * half + 1
    return total.max() / area


def screen(frames):
    channel = np.arange(256, dtype=np.float32) / 255
    linear = np.where(channel <= .04045, channel / 12.92, ((channel + .055) / 1.055)**2.4)
    shape = frames.shape[1:3]
    way = np.zeros(shape)
    changes = np.zeros((60, 2, *shape), dtype=np.int8)
    count = np.zeros((2, *shape), dtype=np.int16)
    worst = np.zeros(3)
    for i, frame in enumerate(frames):
        r, g, b = linear[frame].transpose(2, 0, 1)
        light = .2126*r + .7152*g + .0722*b
        x = .4124*r + .3576*g + .1805*b
        z = .0193*r + .1192*g + .9505*b
        d = np.maximum(x + 15*light + 3*z, 1.e-8)
        u, v = 4*x/d, 9*light/d
        red = (r > 0) & (r >= .8*(r+g+b))
        if i:
            up = (way <= 0) & (light-turn >= .1) & (turn < .8)
            down = (way >= 0) & (turn-light >= .1) & (light < .8)
            way[up], way[down] = 1, -1
            turn = np.where(up | down | ((way > 0) & (light > turn)) |
                            ((way < 0) & (light < turn)), light, turn)
            # Conservatively count every large UCS transition involving saturated red.
            changed = (red | prior) & ((u-prev_u)**2 + (v-prev_v)**2 > .2**2)
            slot = changes[i % 60]
            count -= slot
            slot[0], slot[1] = up | down, changed
            count += slot
            if i >= 59:
                general, saturated = count >= 8
                worst = np.maximum(worst, [field(general), field(saturated), field(general | saturated)])
        else:
            turn = light
        prev_u, prev_v, prior = u, v, red
    return worst


def check(path):
    width, height = map(int, path.stem.split("-")[-1].split("x"))
    frames = np.memmap(path, dtype=np.uint8, mode="r").reshape(-1, height, width, 3)
    if len(frames) < 60:
        raise ValueError("Need at least one second of samples")
    light, red, both = screen(frames)
    print(f"{path.stem}  general {light:.2%}  red {red:.2%}  combined {both:.2%}")
    return both <= .25


if __name__ == "__main__":
    test = np.zeros((120, 40, 40, 3), np.uint8)
    assert not screen(test).any()
    test[47:87:5, :, :, 0] = 255
    assert (screen(test) == 1).all()  # straddles the one-second boundary
    if not sys.argv[1:] or not all([check(Path(p)) for p in sys.argv[1:]]):
        sys.exit(1)
