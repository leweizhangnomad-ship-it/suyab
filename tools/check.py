"""Verify shipped game inputs, then optionally exercise the controller in Godot."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
STREET = "routes people crowd encounters dusk daylight sounds notes flow passage live".split()
COURT = "learning practice still distance interrupted patient".split()


def verify_assets():
    """Check the original source data, independent of Godot's import cache."""
    expected = set()
    for manifest, directory, count in [
        ("preview.json", "inputs", 41), ("quarter/assets.json", "quarter/art", 57)
    ]:
        pins = json.loads((GAME / manifest).read_text(encoding="utf-8"))["items"]
        if len(pins) != count:
            raise SystemExit(f"Unexpected record count in {manifest}")
        for pin in pins:
            name = pin["file"]
            if Path(name).name != name or Path(name).suffix not in {".glb", ".wav", ".png"}:
                raise SystemExit(f"Unexpected resource in {manifest}")
            path = GAME / directory / name
            if not path.is_file() or path in expected:
                raise SystemExit(f"Missing or duplicate asset: {directory}/{name}")
            expected.add(path)
            if hashlib.sha256(path.read_bytes()).hexdigest() != pin["sha256"]:
                raise SystemExit(f"Different from the shipped asset: {directory}/{name}")
    print(f"Assets OK ({len(expected)} verified)", flush=True)


def run_engine(engine, full):
    with tempfile.TemporaryDirectory(prefix="suyab-") as logs:
        def execute(label, args, marker=None):
            cmd = [engine, "--headless", "--path", str(GAME),
                   "--log-file", str(Path(logs) / (label + ".log")), *args]
            try:
                p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                   encoding="utf-8", errors="replace", timeout=300)
            except FileNotFoundError:
                raise SystemExit("Godot not found. Pass --godot with the executable path.")
            except subprocess.TimeoutExpired:
                raise SystemExit(f"Timed out after 300 seconds: {label}")
            if (p.returncode or "ERROR:" in p.stdout or
                    (marker and marker not in p.stdout) or
                    (label.startswith("duel-") and "ticks, OK" not in p.stdout)):
                print(p.stdout[-4000:])
                raise SystemExit(f"Failed: {label}")
            print(label, "OK", flush=True)

        execute("import", ["--import"])
        for case in STREET if full else ["routes", "encounters", "passage"]:
            execute("walk-" + case, ["--fixed-fps", "60", "--quit-after", "14000",
                                     "--", "walk-test", case], "QUARTER CHECK 0 errors")
        for case in COURT if full else ["learning"]:
            execute("duel-" + case, ["--quit-after", "90", "--", "duel-test", "check", case],
                    f"BOUT check {case} ")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Godot 4.8 executable name or path")
    parser.add_argument("--full", action="store_true", help="Run all 11 street checks and 6 replay cases")
    args = parser.parse_args()
    if args.full and not args.godot:
        parser.error("--full requires --godot")
    verify_assets()
    if args.godot:
        run_engine(args.godot, args.full)
