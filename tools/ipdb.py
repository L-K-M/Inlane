"""Convert a downloaded Ipdb.Database JSON snapshot to Inlane's optional ipdb.txt."""

import json
import sys


def ratings(snapshot):
    for machine in snapshot["Data"]:
        score = machine.get("AverageFunRating")
        year = (machine.get("DateOfManufacture") or "")[:4]
        maker = (machine.get("ManufacturerShortName") or "").split(", of ")[0]
        if not (score and year and maker):
            continue
        fields = [machine["Title"], maker, year, machine.get("TypeShortName") or "",
                  str(machine["IpdbId"]), str(score)]
        if all("|||" not in field and len(field.splitlines()) <= 1 for field in fields):
            yield "|||".join(fields)


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8-sig") as source:
        rows = list(ratings(json.load(source)))
    if not rows:
        sys.exit("The snapshot contains no IPDB ratings.")
    with open(sys.argv[2], "w", encoding="utf-8") as output:
        for row in rows:
            print(row, file=output)
