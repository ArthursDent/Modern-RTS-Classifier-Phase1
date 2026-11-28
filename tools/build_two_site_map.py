"""Package approved planning data; --check verifies the checked-in runtime copy."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def build():
    result = {"schema_version": 1, "revision": "two_site_hub_resources_v1", "translation_m": [3585, 1250], "metres_per_unit": 4000 / 960}
    result["provenance"] = {}
    for key, filename in (("layout", "two-site-layout.json"), ("placement", "two-site-placement-draft.json")):
        raw = (ROOT / "planning" / filename).read_bytes()
        result[key] = json.loads(raw)
        result["provenance"][key] = {"source": "planning/" + filename, "sha256": hashlib.sha256(raw).hexdigest()}
    raw = (ROOT / "outputs/layout-fit/source-audit.json").read_bytes()
    result["source_audit"] = json.loads(raw)
    result["provenance"]["source_audit"] = {"source": "outputs/layout-fit/source-audit.json", "sha256": hashlib.sha256(raw).hexdigest()}
    return json.dumps(result, indent=2, ensure_ascii=False) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    destination = ROOT / "shared" / "two_site_map.json"
    expected = build()
    if args.check:
        assert destination.read_text(encoding="utf-8") == expected, "Runtime map differs from approved sources"
        print("PASS: packaged map provenance and complete canonical values")
    else:
        destination.write_text(expected, encoding="utf-8")
