"""Build and verify the SourceMod extension archive from the package map."""
import argparse
import hashlib
import json
import os
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZipFile

parser = argparse.ArgumentParser()
parser.add_argument("action", choices=("pack", "verify"))
args = parser.parse_args()
spec = json.loads(Path(__file__).with_name("package-map.json").read_text())
files = spec["files"]
archive = Path("dist") / spec["archive"]
if args.action == "pack":
    archive.parent.mkdir(exist_ok=True)
    with NamedTemporaryFile(dir=archive.parent, delete=False) as temp:
        staging = Path(temp.name)
    try:
        with ZipFile(staging, "w", compression=ZIP_DEFLATED) as output:
            for name, source in files.items():
                output.write(source, name)
        staging.chmod(0o644)
        os.replace(staging, archive)
    finally:
        staging.unlink(missing_ok=True)
with ZipFile(archive) as result:
    if sorted(result.namelist()) != sorted(files):
        raise ValueError("Unexpected archive members")
    for name, source in files.items():
        if result.read(name) != Path(source).read_bytes():
            raise ValueError(f"Content mismatch for {name}")
    binary = result.read("addons/sourcemod/extensions/dbi.pgsql.ext.so")
    if binary[:6] != b"\x7fELF\x01\x01" or int.from_bytes(binary[18:20], "little") != 3:
        raise ValueError("Expected Linux x86 ELF")
    print(f"{hashlib.sha256(binary).hexdigest()}  dbi.pgsql.ext.so")
