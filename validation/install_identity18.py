"""Canonical B18 production and install manifests."""
import hashlib
import json

from harness.run_offline import install_manifest_path

BUILD = "R9_SMM_143_FIX_B18"
SOURCE_MANIFEST = "SMM_143_SOURCE_FILES_SHA256.txt"
SOURCE_FINGERPRINT = "SMM_143_SOURCE_FINGERPRINT.json"
MARKER = "mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua"


def sha(data):
    return hashlib.sha256(data).hexdigest()


def files(root):
    return {path.relative_to(root).as_posix(): path for path in root.rglob("*") if path.is_file()}


def source_inventory(root):
    rows = []
    for path, file in sorted(files(root).items()):
        if not path.startswith("mods/"):
            continue
        data = file.read_bytes()
        if path == MARKER:
            lines = data.splitlines(keepends=True)
            assert b"NEXT68.1_SOURCE_ID" in lines[1]
            data = b"".join(lines[:1] + lines[2:])
        rows.append(f"{sha(data)}  {path}\n")
    return "".join(rows)


def write_manifest(root):
    manifest = install_manifest_path(root)
    manifest.parent.mkdir(parents=True, exist_ok=True)
    manifest.write_text(
        "".join(f"{sha(file.read_bytes())}  {path}\n"
                for path, file in sorted(files(root).items()) if file != manifest), encoding="utf-8", newline="",
    )
    return manifest


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
