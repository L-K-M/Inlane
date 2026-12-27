"""Generate an invented PinballX library in a NEW folder. Requires Pillow."""
from pathlib import Path
from string import ascii_uppercase
from sys import argv

from PIL import Image, ImageDraw, ImageFont

LONG = "Farside Speedway and the Lost Machines of the Northern Coast Special Edition"
PALETTES = [
    ("#131c36", "#338baf", "#fac341"), ("#982c19", "#fc8c34", "#ffd98a"),
    ("#255951", "#47a68c", "#ffe397"), ("#35223a", "#c53450", "#f8ad7b"),
    ("#163854", "#279bbc", "#dfefcb"), ("#6d294a", "#ef7740", "#fbc65b"),
]
FONT = str(Path(__file__).resolve().parents[1] / "fonts/BarlowCondensed-Bold.ttf")


def pattern(path, n, title, wide=False):
    """Broad light and dark lanes, highlights, circular inserts and fine rails."""
    ink, paint, lit = PALETTES[n % len(PALETTES)]
    w, h = (768, 432) if wide else (360, 640)
    image = Image.new("RGB", (w, h), ink)
    pen = ImageDraw.Draw(image)
    for i in range(12):
        x = w * i // 12
        pen.polygon([(w // 2, 350), (x, 0), (x + 18, 0)], paint)
    for side in [0, 1]:
        x = side * w
        for i in range(5):
            r = 68 + i * 10
            y = 480 - (n % 5) * 12
            pen.ellipse((x-r, y-r, x+r, y+r), outline=[paint, lit][i % 2], width=5)
        pen.line((x, 510, w//2 + (2*side-1)*45, 588), lit, width=12)
    for i in range(3 + n % 3):
        x = 65 + (i*71 + n*43) % (w-130)
        y = 64 + (i*103 + n*13) % 162
        for r, color in [(39, ink), (35, lit), (29, paint), (21, ink), (13, lit)]:
            pen.ellipse((x-r, y-r, x+r, y+r), color)
    for i in range(3):
        x = w//2 + (i-1)*49
        pen.ellipse((x-12, 385, x+12, 409), lit, outline=ink, width=3)
    pen.text((w//2, 302), title.upper(), anchor="mm", font=ImageFont.truetype(FONT, 58 if wide else 36),
             fill=lit, stroke_width=5, stroke_fill=ink)
    image.save(path)


def arcade(root):
    """Sixty video games with square pictures, some of them played."""
    names = "Comet Rider,Dust Devils,Gear Jam,Hyper Moth,Ink Raiders,Laser Loop,Mole Patrol,Neon Fists,Orbit Ace,Pixel Pike,Star Janitor,Turbo Snail".split(",")
    media = root / "Media/MAME/Table Images"
    media.mkdir(parents=True)
    (root / "Databases/MAME").mkdir()
    with (root / "Config/PinballX.ini").open("a") as config:
        config.write("[System_1]\nName=MAME\nEnabled=True\nExecutable=mame.exe\nParameters=[TABLEFILE]\n")
    games, history = [], []
    for n in range(60):
        title = names[n % 12] + ["", " II", " III", " Turbo", " Deluxe"][n // 12]
        games.append(f'<game name="g{n}"><description>{title}</description><manufacturer>{["Nichibo", "Taiyo", "Gremlin Works"][n % 3]}'
                     f'</manufacturer><year>{1979 + n % 16}</year></game>')
        if n % 11 == 0:
            history.append(f"[System_1_g{n}]\nLastPlayed={1 + n % 27}/11/2025 20:15\nSecondsPlayed=900\nTimesPlayed=2")
        ink, paint, lit = PALETTES[n % len(PALETTES)]
        image = Image.new("RGB", (480, 560), ink)
        pen = ImageDraw.Draw(image)
        for row in range(4):
            for column in range(7):
                x, y = 50 + column * 56, 120 + row * 48
                pen.rectangle((x, y, x + 32, y + 22), [paint, lit][(row + n) % 2])
        pen.polygon([(240, 460), (212, 510), (268, 510)], lit)
        pen.text((240, 60), title.upper(), anchor="mm", font=ImageFont.truetype(FONT, 46), fill=lit)
        image.save(media / f"g{n}.png")
    (root / "Databases/MAME/MAME.xml").write_text("<menu>\n" + "\n".join(games) + "\n</menu>")
    with (root / "Databases/Statistics.ini").open("a") as statistics:
        statistics.write("\n" + "\n".join(history))


def generate(root, sparse):
    root.mkdir()
    (root / "Config").mkdir()
    (root / "Config/PinballX.ini").write_text(
        "[PinballFX3]\nEnabled=True\nExecutable=Fixture.exe\nParameters=[TABLEFILE]\n")
    db = root / "Databases/Pinball FX3"
    db.mkdir(parents=True)
    media = root / "Media/Pinball FX3"
    for name in ["Table Images", "Backglass Images"]:
        (media / name).mkdir(parents=True)
    games, history = [], []
    for n in range(416):
        code = ascii_uppercase[n // 16] + str(n % 16 + 1).zfill(2)
        title = {"F01": "Fish Tales", "F02": LONG, "G01": "Getaway"}.get(code, code + " Rally")
        maker = {"F01": "Williams", "F02": "International Amusement Workshop", "G01": "Williams"}.get(
            code, ["Aurora", "Cobalt", "Beacon", "Sol"][n % 4])
        year = 1992 if code in ("F01", "F02", "G01") else 1963 + n % 59
        games.append(f'<game name="{code}"><description>{title}</description><manufacturer>{maker}</manufacturer>'
                     f'<year>{year}</year><rating>{n % 6}</rating><type>SS</type></game>')
        history.append(f"[PinballFX3_{code}]")
        if code in ("F01", "F02") or n % 23 == 0:
            history.append("Favorite=True")
        if code == "F01" or n % 9 == 0:
            date = "25/12/2025" if code == "F01" else f"{1+n%27}/10/2024"
            history.append(f"LastPlayed={date} 14:30\nSecondsPlayed=360\nTimesPlayed=3\nHighScore_1=ACE|1234567")
        if code == "F02" or (sparse and code != "F01"):
            continue
        pattern(media / f"Table Images/{code}.png", n, title)
        if n % 8 == 0:
            pattern(media / f"Backglass Images/{code}.png", n, title, True)
    (db / "Pinball FX3.xml").write_text("<menu>\n" + "\n".join(games) + "\n</menu>")
    (root / "Databases/Statistics.ini").write_text("\n".join(history))


if __name__ == "__main__":
    generate(Path(argv[1]), "--sparse" in argv)
    if "--arcade" in argv:
        arcade(Path(argv[1]))
