"""Verify actual published-reader compatibility, selection and safe file output."""
import hashlib
import json
import math
import os
from pathlib import Path
import subprocess
import tempfile
import warnings

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "_build"
BUILD.mkdir(exist_ok=True)
MOON = os.environ.get("MOON_BIN", "moon")
subprocess.run([MOON, "build", "--target", "js", "--deny-warn"], cwd=ROOT, check=True)
CLI = BUILD / "js/debug/build/cmd/main/main.js"
warnings.filterwarnings("ignore", category=FutureWarning)
import georinex as gr
import numpy as np


def moon(command, path, *, success=True):
    result = subprocess.run(
        ["node", str(CLI), command, str(path)], cwd=ROOT,
        capture_output=True, text=True, encoding="utf-8", check=False,
    )
    assert (result.returncode == 0) == success, (result.stdout, result.stderr)
    return json.loads(result.stdout if success else result.stderr)


def timestamp(text):
    year, month, day, hour, minute, seconds = text.split()
    whole, _, fraction = seconds.partition(".")
    return np.datetime64(
        f"{int(year):04d}-{int(month):02d}-{int(day):02d}T"
        f"{int(hour):02d}:{int(minute):02d}:{int(whole):02d}.{fraction.ljust(7, '0')}",
        "ns",
    )


def compare_reader(path):
    reference = gr.load(path, useindicators=True)
    observed = moon("data", path)
    count = 0
    indicators = 0
    unexposed = 0
    for epoch in observed:
        if epoch["flag"] > 1:
            continue
        time = timestamp(epoch["time"])
        for satellite in epoch["satellites"]:
            for field in satellite["observations"]:
                code, expected = field["code"], field["value"]
                actual = float(reference[code].sel(time=time, sv=satellite["id"]).values)
                if expected is None:
                    assert math.isnan(actual), (satellite["id"], field)
                else:
                    assert actual == expected, (satellite["id"], field, actual)
                count += 1
                for suffix in ("lli", "ssi"):
                    if code + suffix not in reference:
                        if field[suffix] is not None:
                            assert suffix == "lli" and not code.startswith(("L1", "L2"))
                            unexposed += 1
                        continue
                    actual = float(reference[code + suffix].sel(time=time, sv=satellite["id"]).values)
                    expected = field[suffix]
                    if expected is None:
                        assert math.isnan(actual), (code, suffix, actual)
                    else:
                        assert actual == expected, (code, suffix, actual, expected)
                    indicators += 1
    return {"data_fields": count, "indicator_fields": indicators,
            "reference_unexposed_lli_fields": unexposed,
            "epochs": len(reference.time), "satellites": len(reference.sv)}


def select(work, source, name, **options):
    output = work / name
    request = work / (name + ".json")
    request.write_text(json.dumps({"input": str(source), "output": str(output), **options}), encoding="utf-8")
    moon("select", request)
    return output, request


records = []
sources = json.loads((ROOT / "examples/SOURCES.json").read_text(encoding="utf-8"))
with tempfile.TemporaryDirectory(prefix="rinex-", dir=BUILD) as scratch:
    work = Path(scratch)
    for item in sources:
        path = ROOT / "examples" / item["file"]
        assert hashlib.sha256(path.read_bytes()).hexdigest() == item["sha256"]
        summary = moon("audit", path)
        cross_check = compare_reader(path)
        round_trip, request = select(work, path, item["file"] + ".roundtrip")
        assert moon("data", round_trip) == moon("data", path)
        assert compare_reader(round_trip) == cross_check
        before = round_trip.read_bytes()
        assert "existing files" in moon("select", request, success=False)["error"]
        assert round_trip.read_bytes() == before
        records.append({"file": item["file"], "version": summary["version"], **cross_check})

    path = ROOT / "examples/ceda-64epochs.obs"
    projected, request = select(
        work, path, "galileo-window.obs",
        start="2018 07 29 00 00 15.0000000", end="2018 07 29 00 08 15.0000000",
        systems=["E"], codes=["C1C", "L1C", "C5Q", "L5Q"],
    )
    sliced = moon("data", projected)
    assert len(sliced) == 25
    assert all(sat["id"].startswith("E") for epoch in sliced for sat in epoch["satellites"])
    assert all(field["code"] in ["C1C", "L1C", "C5Q", "L5Q"]
               for epoch in sliced for sat in epoch["satellites"] for field in sat["observations"])
    projection = compare_reader(projected)
    assert "TIME OF FIRST OBS" in projected.read_text()
    negative = work / "bad.obs"
    negative.write_text(path.read_text().replace("  0  1", "  0  2", 1), encoding="ascii")
    assert "error" in moon("audit", negative, success=False)

report = {
    "status": "passed", "reference": "GeoRinex " + gr.__version__,
    "fixtures": records, "projection": projection,
    "round_trip_fields_and_indicators": True, "safe_existing_file": True,
    "invalid_epoch_rejected": True,
}
(BUILD / "verification.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
print(json.dumps(report, indent=2))
