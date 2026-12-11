"""Verify the fixed raw snapshot without network access or third-party packages."""
from pathlib import Path
import gzip
import hashlib
import json

root = Path(__file__).resolve().parents[1]
manifest = json.loads((root / "data/source_manifest.json").read_text())
path = root / manifest["snapshot_file"]
compressed = path.read_bytes()
if hashlib.sha256(compressed).hexdigest() != manifest["gzip_sha256"]:
    raise SystemExit("Compressed snapshot checksum mismatch; investigate before analysis.")
if hashlib.sha256(gzip.decompress(compressed)).hexdigest() != manifest["raw_csv_sha256"]:
    raise SystemExit("Raw CSV checksum mismatch; investigate before analysis.")
print("Snapshot verified: " + manifest["snapshot_date_local"] + "; " + manifest["raw_csv_sha256"])
