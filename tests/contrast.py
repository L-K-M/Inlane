"""Measure painted regions of the fixture PNGs, before conversion to JPEG."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image


def light(rgb):
    c = np.asarray(rgb, dtype=float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055)**2.4) @ [.2126, .7152, .0722] + .05


def paint(scene, rect, pairs):
    area = Image.open(folder / (scene + '.png')).convert('RGB').crop(rect)
    colors = {bytes(rgb).hex(): n for n, rgb in area.getcolors(area.width * area.height)}
    for fg, bg, minimum in pairs:
        for color in (fg, bg):
            if colors.get(color, 0) < 50:
                raise ValueError(f'{scene} missing solid pixels for {color}')
        a, b = [light(list(bytes.fromhex(color))) for color in (fg, bg)]
        ratio = max(a, b) / min(a, b)
        print(f'{scene} {fg}/{bg} {ratio:.2f}')
        if ratio < minimum:
            raise ValueError(f'{scene} needs {minimum}:1')


def drums():
    image = np.asarray(Image.open(folder / 'fish-backglass.png').convert('RGB'))
    for x in range(86, 660, 144):
        # Compare solid stroke interiors with the paper on the same scanline.
        # Exclude the rim, antialiasing and rows without a digit.
        drum = image[1703:1873, x+3:x+133]
        ink = drum.max(axis=2) <= 26
        rows = ink.sum(axis=1) >= 5
        values = light(drum[rows])
        worst = (values.max(axis=1) / values.min(axis=1)).min()
        print(f'drum {x} minimum {worst:.2f}')
        if worst < 4.5 or rows[:4].any() or rows[-4:].any():
            raise ValueError('Reel contrast or clearance')


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    for scene, enamel, primary, secondary, red, here, band, key, plate in [
        ('fish', 'b0ab9b', '1a1815', '3f3b32', '80110d', 'a01b17', '1c4690', 'eae7dc', '1a1815'),
        ('night', '24211c', 'ebe5d6', 'b5ae9d', 'f2705f', 'c93a30', '4f86e0', '1a1815', 'dcd8cb')
    ]:
        paint(scene + '-playfield', (0, 1540, 1080, 1920), [
            (primary, enamel, 7), (secondary, enamel, 4.5), (red, enamel, 4.5),
            ('ffffff', here, 4.5), (here, enamel, 3), (band, enamel, 3), (key, plate, 7)])
    paint('note-playfield', (28, 1200, 1052, 1420), [('1f4fa3', 'cfcabc', 4.5)])
    paint('table-playfield', (28, 1626, 1052, 1758), [('1a1815', 'ffc94d', 7)])
    paint('sheet-playfield', (60, 300, 1020, 1100), [('f3efe4', '1d1b18', 7)])
    paint('fish-backglass', (90, 1100, 1830, 1660), [
        ('ffd98a', '0d0c0b', 7), ('b9b3a4', '0d0c0b', 7)])
    drums()
