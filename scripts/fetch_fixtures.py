"""Recreate the pinned, unmodified gAGE sample and a 64-epoch CEDA excerpt."""
import gzip
import hashlib
import json
from pathlib import Path
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
REVISION = "8d1210a0f1ada71ff7b8d0484cfaf22ff154a38e"
BASE = f"https://raw.githubusercontent.com/geospace-code/georinex/{REVISION}/src/georinex/tests/data/"
sources = []
for filename, output in [
    ("obs3.01gage.10o", "gage-3.01.obs"),
    ("CEDA00USA_R_20182100000_23H_15S_MO.rnx.gz", "ceda-64epochs.obs"),
]:
    url = BASE + filename
    downloaded = urllib.request.urlopen(url, timeout=40).read()
    content = gzip.decompress(downloaded) if filename.endswith(".gz") else downloaded
    source_hash = hashlib.sha256(downloaded).hexdigest()
    transformation = "verbatim file"
    if output.startswith("ceda"):
        lines = content.decode("ascii").splitlines(keepends=True)
        seen = 0
        excerpt = []
        for line in lines:
            if line.startswith(">"):
                seen += 1
                if seen == 65:
                    break
            excerpt.append(line)
        content = "".join(excerpt).encode("ascii")
        transformation = "original header and first 64 complete epochs, unchanged fields"
    (ROOT / "examples" / output).write_bytes(content)
    sources.append({
        "file": output, "url": url, "revision": REVISION,
        "download_sha256": source_hash, "sha256": hashlib.sha256(content).hexdigest(),
        "transformation": transformation, "license": "MIT, GeoRinex distribution",
    })
(ROOT / "examples/SOURCES.json").write_text(json.dumps(sources, indent=2) + "\n", encoding="utf-8")
print(json.dumps(sources, indent=2))
