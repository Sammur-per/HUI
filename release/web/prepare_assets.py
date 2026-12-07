from pathlib import Path
import argparse
import hashlib
import json
import shutil

root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description="Restore verified Web resources from a HUI asset checkout.")
parser.add_argument("source", type=Path, nargs="?", default=root.parents[1])
source = parser.parse_args().source.resolve()
manifest = json.loads((root / "asset-sha256.json").read_text(encoding="utf-8"))
missing = []
for name, expected in manifest.items():
    target = root / name
    for candidate in (target, source / name):
        if candidate.is_file():
            with candidate.open("rb") as stream:
                matches = hashlib.file_digest(stream, "sha256").hexdigest() == expected
            if matches:
                if candidate != target:
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(candidate, target)
                break
    else:
        missing.append(name)
if missing:
    raise SystemExit("Missing or mismatched assets: " + str(len(missing)) + "\n" + "\n".join(missing))
print("Verified", len(manifest), "resource files")
