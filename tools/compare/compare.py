#!/usr/bin/env python3
"""Screenshot-compare two A7800 builds over a folder of .a78 ROMs.

Runs each ROM in both emulators with tools/compare/shots.lua (same input at the
same frames), then compares the four snapshots pixel by pixel and writes
report.csv and report.md in the output folder.

  python3 compare.py --ref /path/to/a7800-5.2 --new /path/to/a7800 \
      --roms "/path/to/PROPack" --out /tmp/cmp --rompath /path/to/bios -j 4

The reference and the new build each need their own hash folder next to the
binary (hash/a7800.xml with the xm and hiscore entries) and a rompath that
holds highscre.bin (for XM and HSC games).
"""
import argparse, csv, hashlib, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
SHOTS = ["1.png", "2.png", "3.png", "4.png"]


def header_info(path):
    with open(path, "rb") as f:
        h = f.read(128)
    if len(h) < 128 or h[1:10] != b"ATARI7800":
        return {"pal": "PAL" in str(path).upper().split(os.sep), "xm": False}
    return {"pal": bool(h[57] & 1), "xm": bool(h[63] & 1)}


def machine_args(info):
    machine = "a7800p" if info["pal"] else "a7800"
    return machine


def run(emu, rom, info, outdir, rompath, timeout):
    outdir.mkdir(parents=True, exist_ok=True)
    for s in SHOTS:
        (outdir / s).unlink(missing_ok=True)
    emu = Path(emu).resolve()
    args = [str(emu), machine_args(info)]
    if info["xm"]:
        args += ["-cart1", "xm", "-cart2", str(rom)]
    else:
        args += ["-cart", str(rom)]
    args += ["-rompath", rompath, "-hashpath", str(emu.parent / "hash"),
             "-snapshot_directory", str(outdir), "-snapname", "%i",
             "-autoboot_script", str(HERE / "shots.lua"),
             "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
             "-noreadconfig", "-cfg_directory", str(outdir / "cfg"),
             "-nvram_directory", str(outdir / "nvram"), "-window", "-seconds_to_run", "90"]
    t = time.time()
    try:
        env = dict(os.environ, DISPLAY=os.environ.get("DISPLAY", ":99"))  # SDL needs an X display even with -video none (use Xvfb)
        p = subprocess.run(args, cwd=str(outdir), capture_output=True, timeout=timeout, env=env)
        rc = p.returncode
        err = (p.stderr or b"").decode(errors="replace")[-300:]
    except subprocess.TimeoutExpired:
        rc, err = "timeout", ""
    return rc, err, time.time() - t


def load(path):
    from PIL import Image
    return Image.open(path).convert("RGB")


def diff(a, b):
    """Return (identical, fraction of differing pixels)."""
    if not a.exists() or not b.exists():
        return None, None
    if hashlib.md5(a.read_bytes()).digest() == hashlib.md5(b.read_bytes()).digest():
        return True, 0.0
    ia, ib = load(a), load(b)
    if ia.size != ib.size:
        return False, 1.0
    from PIL import ImageChops
    d = ImageChops.difference(ia, ib).convert("L").point(lambda v: 255 if v else 0)
    n = sum(d.histogram()[255:])
    return n == 0, n / (ia.size[0] * ia.size[1])


def snapfile(d, s):
    # MAME writes <snapname>.png inside a folder named after the machine
    hits = list(d.glob("**/" + s))
    return hits[0] if hits else d / s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True)
    ap.add_argument("--new", required=True)
    ap.add_argument("--roms", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--rompath", required=True)
    ap.add_argument("-j", type=int, default=os.cpu_count() or 2)
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--only", default="", help="substring filter on ROM path")
    a = ap.parse_args()

    roms = sorted(p for p in Path(a.roms).rglob("*.a78") if a.only in str(p))
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)

    def one(i_rom):
        i, rom = i_rom
        info = header_info(rom)
        key = f"{i:04d}"
        res = {"id": key, "rom": str(rom.relative_to(a.roms)), "pal": info["pal"], "xm": info["xm"]}
        for tag, emu in (("ref", a.ref), ("new", a.new)):
            if all(snapfile(out / tag / key, s).exists() for s in SHOTS):
                res[tag + "_rc"], res[tag + "_err"], res[tag + "_secs"] = "kept", "", 0
                continue  # already captured by an earlier, interrupted run
            rc, err, secs = run(emu, rom, info, out / tag / key, a.rompath, a.timeout)
            res[tag + "_rc"] = rc
            res[tag + "_err"] = err.strip().replace("\n", " | ")
            res[tag + "_secs"] = round(secs, 1)
        worst = 0.0
        same = 0
        missing = 0
        for s in SHOTS:
            ident, frac = diff(snapfile(out / "ref" / key, s), snapfile(out / "new" / key, s))
            res["shot" + s[0]] = "missing" if ident is None else ("same" if ident else f"{frac:.4f}")
            if ident is None:
                missing += 1
            elif ident:
                same += 1
            else:
                worst = max(worst, frac)
        res["status"] = ("identical" if same == 4 else
                         "missing" if missing else
                         "minor" if worst < 0.01 else "different")
        print(f"[{key}] {res['status']:9s} {res['rom']}", flush=True)
        return res

    with ThreadPoolExecutor(max_workers=a.j) as ex:
        results = list(ex.map(one, enumerate(roms)))

    cols = ["id", "rom", "pal", "xm", "status", "shot1", "shot2", "shot3", "shot4",
            "ref_rc", "new_rc", "ref_secs", "new_secs", "ref_err", "new_err"]
    with open(out / "report.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        for r in results:
            w.writerow({c: r.get(c, "") for c in cols})

    counts = {}
    for r in results:
        counts[r["status"]] = counts.get(r["status"], 0) + 1
    with open(out / "report.md", "w") as f:
        f.write(f"# A7800 screenshot comparison\n\n{len(results)} ROMs, 4 snapshots each.\n\n")
        for k in ("identical", "minor", "different", "missing"):
            f.write(f"- {k}: {counts.get(k, 0)}\n")
        f.write("\n## Not identical\n\n| id | ROM | status | 1 | 2 | 3 | 4 |\n|---|---|---|---|---|---|---|\n")
        for r in results:
            if r["status"] != "identical":
                f.write(f"| {r['id']} | {r['rom']} | {r['status']} | {r['shot1']} | {r['shot2']} | {r['shot3']} | {r['shot4']} |\n")
    print(counts)


if __name__ == "__main__":
    main()
