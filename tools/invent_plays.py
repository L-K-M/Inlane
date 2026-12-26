#!/usr/bin/env python3
"""Replaces the play history in a COPY of a PinballX folder by invented data, so that pictures
of the menu can be published: python3 tools/invent_plays.py COPY_OF_PINBALLX

Keeps nothing of the real file except the names of the tables."""
import random
import re
import sys
from pathlib import Path

FAVOURITES = ("medieval", "funhouse", "cueball", "twilight")
PLAYED = FAVOURITES + ("fishtales", "whitewater", "ofmagic", "friendship", "lancers", "kingofdiamonds", "jokerz", "taxi")
SCORES = "\nhighscore_1=ANN|48250000\nhighscore_2=TOM|31740000\nhighscore_3=ZOE|22908000"


def main():
    path = Path(sys.argv[1]) / "Databases" / "Statistics.ini"
    raw = path.read_bytes()
    text = raw.decode("utf-16" if raw[:2] == b"\xff\xfe" else "latin-1")
    names = re.findall(r"^\[(.+?)\]", text, re.M)
    chance = random.Random(1966)

    def is_one(name, words):
        return any(word in re.sub("[^a-z]", "", name.lower()) for word in words)

    chosen = [name for name in names if is_one(name, PLAYED)] + chance.sample(names, min(25, len(names)))
    parts = []
    for name in dict.fromkeys(chosen):
        month, day, hour = chance.randint(1, 11), chance.randint(1, 28), chance.randint(1, 11)
        parts.append(
            f"[{name}]\nlastplayed={month}/{day}/2026 {hour}:15:00 PM\ntimesplayed={chance.randint(1, 9)}\n"
            f"secondsplayed={chance.randint(400, 9000)}\nfavorite={is_one(name, FAVOURITES)}"
            + (SCORES if is_one(name, ("medieval",)) else ""))
    path.write_text("\n".join(parts) + "\n", encoding="latin-1")
    print(f"{len(names)} real entries replaced by {len(parts)} invented ones")


main()
