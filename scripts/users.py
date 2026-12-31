#!/usr/bin/env python3
"""How many systems run Duxova: the weekly numbers that Fedora publishes. See Privacy in README.md.

Usage: scripts/users.py [--weeks 8] [--os Duxova]
Each system counts once a week, without an identifier. "Settled" are those older than a week, so without most live
sessions and short tries. Systems that were off, or have counting turned off, are missing.
"""
import argparse, collections, csv, sys, urllib.request

URL = "https://data-analysis.fedoraproject.org/csv-reports/countme/totals.csv"
FIELDS = "week_start week_end hits os_name os_version os_variant os_arch sys_age repo_tag repo_arch".split()


def tail(weeks):
    """The file is some 700 MB with the newest week last, about 3 MB each: fetch only the end."""
    size = weeks * 4_000_000
    request = urllib.request.Request(URL, headers={"Range": f"bytes=-{size}", "User-Agent": "curl/8"})
    with urllib.request.urlopen(request, timeout=60) as reply:
        if reply.status != 206:
            sys.exit("the server sends only the whole file; not doing that")
        lines = reply.read().decode().splitlines()[1:]  # the first line is cut off
    return [dict(zip(FIELDS, row)) for row in csv.reader(lines) if len(row) == len(FIELDS)]


def count(rows, name):
    """Per week: all, settled, and per version. A system asks for more than one repository, so only that of the updates."""
    weeks = collections.defaultdict(lambda: [0, 0, collections.Counter()])
    for row in rows:
        if row["os_name"] == name and row["repo_tag"].startswith("updates-released-f") and row["sys_age"] in "1234":
            week, hits = weeks[row["week_end"]], int(row["hits"])
            week[0] += hits
            week[1] += hits if row["sys_age"] != "1" else 0
            week[2][row["os_version"]] += hits
    return weeks


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--weeks", type=int, default=8)
    parser.add_argument("--os", default="Duxova", help='another one to compare, such as "Ultramarine"')
    args = parser.parse_args()
    rows = tail(args.weeks)
    known = sorted({row["week_end"] for row in rows})[-args.weeks:]
    found = count(rows, args.os)
    print(f"{args.os}\nweek until      all  settled  versions")
    for week in known:
        everyone, settled, versions = found.get(week, (0, 0, {}))
        print(f"{week}  {everyone:7}  {settled:7}  " + ", ".join(f"{v}: {n}" for v, n in sorted(versions.items())))
