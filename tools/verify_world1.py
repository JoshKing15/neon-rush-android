"""Replay a fixed diagnostic and check World 1 in normal and preview modes."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot")
    parser.add_argument("--output", type=Path, default=Path("reports/world1"))
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    root = Path(tempfile.mkdtemp(prefix="checks-", dir=args.output.resolve()))
    runner = [sys.executable, str(Path(__file__).with_name("run_autoplay.py"))]
    if args.godot:
        runner.extend(["--godot", args.godot])

    def run(name, suite, *options):
        destination = root / name
        subprocess.run([*runner, "--suite", suite, "--output", str(destination),
                        *options], check=True)
        report, = destination.glob(f"{suite}_*Z.json")
        return report.read_bytes()

    diagnostic = ("--runs", "5", "--seconds", "60", "--seed", "124891")
    first = run("diagnostic", "autoplay", *diagnostic)
    second = run("replay", "autoplay", *diagnostic)
    if first != second:
        raise SystemExit(f"Seed replay differs. Compare diagnostic and replay under {root}")
    print("Identical replay. Full-duration survivors",
          json.loads(first)["full_duration_survivors"], "of 5", flush=True)
    for suite in ("controls", "adventure", "gates", "rewards"):
        run(suite, suite)
    run("preview", "adventure", "--playtest")


if __name__ == "__main__":
    main()
