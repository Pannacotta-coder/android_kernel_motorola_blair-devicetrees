#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0
"""Report the `compatible` strings of a compiled DTB and compare them with
the live DT of the phone and with the blair of_match tables of a kernel tree.

Examples:
  tools/compat-report.py --dtb out/blair-mtp.dtb \\
      --live ~/malmo-dump/dtb/live-compatibles.txt \\
      --kernel-tree ../uni
"""

import argparse
import os
import re
import subprocess
import sys

COMPAT_RE = re.compile(
    r'compatible\s*=\s*("(?:[^"\\]|\\.)*"(?:\s*,\s*"(?:[^"\\]|\\.)*")*)\s*;'
)
STR_RE = re.compile(r'"((?:[^"\\]|\\.)*)"')


def compatibles_from_dtb(dtb, dtc):
    dts = subprocess.run(
        [dtc, "-q", "-I", "dtb", "-O", "dts", dtb],
        check=True, capture_output=True, text=True,
    ).stdout
    out = set()
    for match in COMPAT_RE.finditer(dts):
        out.update(STR_RE.findall(match.group(1)))
    return out


def read_list(path):
    with open(path, encoding="utf-8") as fh:
        return {line.strip() for line in fh if line.strip()}


def blair_of_match(kernel_tree):
    """Return {(driver file, compatible)} for every blair-compatible
    of_device_id in drivers/ of the given kernel tree."""
    try:
        res = subprocess.run(
            ["grep", "-rnE", r'compatible\s*=\s*"[^"]*blair[^"]*"',
             os.path.join(kernel_tree, "drivers")],
            capture_output=True, text=True, check=False,
        )
    except OSError as exc:
        sys.exit("grep failed: {}".format(exc))
    entries = set()
    for line in res.stdout.splitlines():
        path, _, text = line.partition(":")
        for compat in STR_RE.findall(text):
            entries.add((os.path.relpath(path, kernel_tree), compat))
    return entries


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dtb", action="append", required=True,
                    help="compiled .dtb/.dtbo to inspect (repeatable)")
    ap.add_argument("--live", default=os.path.expanduser(
        "~/malmo-dump/dtb/live-compatibles.txt"),
        help="reference compatible list (default: live DT of the phone)")
    ap.add_argument("--kernel-tree", help="6.12 kernel tree for the of_match check")
    ap.add_argument("--dtc", default="dtc")
    ap.add_argument("--no-missing", action="store_true",
                    help="do not print the full list of missing compatibles")
    args = ap.parse_args()

    live = read_list(args.live)
    print("reference (live DT): {} compatibles".format(len(live)))

    dtb_sets = {}
    for dtb in args.dtb:
        dtb_sets[dtb] = compatibles_from_dtb(dtb, args.dtc)
        print("{}: {} compatibles".format(dtb, len(dtb_sets[dtb])))
    print()

    for dtb, compats in dtb_sets.items():
        missing = sorted(live - compats)
        extra = sorted(compats - live)
        print("== {}".format(dtb))
        print("   live compatibles missing from this DT: {}".format(len(missing)))
        print("   DT compatibles not present in the live DT: {}".format(len(extra)))
        if missing and not args.no_missing:
            for compat in missing:
                print("   - {}".format(compat))
        print()

    if args.kernel_tree:
        entries = blair_of_match(args.kernel_tree)
        print("== 6.12 blair of_match (kernel tree: {})".format(args.kernel_tree))
        print("   of_match entries: {}".format(len(entries)))
        dtb_union = set()
        for compats in dtb_sets.values():
            dtb_union |= compats
        ok = 0
        for driver, compat in sorted(entries, key=lambda e: (e[1], e[0])):
            if compat in dtb_union:
                ok += 1
                print("   OK    {:<42} {}".format(compat, driver))
            else:
                print("   MISS  {:<42} {}".format(compat, driver))
        print("   matched: {}/{}".format(ok, len(entries)))


if __name__ == "__main__":
    main()
