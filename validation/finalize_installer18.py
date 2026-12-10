"""Finalize installer metadata and archive the exact candidate bytes."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import zipfile

from assemble_local18 import dependency_fingerprint
from harness.run_offline import EXTERNAL_INSTALL_MANIFEST, install_manifest_path

BUILD = "R9_SMM_143_FIX_B18"
INSTALLER = f"MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_{BUILD}_FULL_INSTALL"
VALIDATION = f"SmartFamily_NEXT68.1_{BUILD}_VALIDATION"
SOURCE_MANIFEST = "SMM_143_SOURCE_FILES_SHA256.txt"
SOURCE_FINGERPRINT = "SMM_143_SOURCE_FINGERPRINT.json"
MARKER = "mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua"
PIN = "59ef25b6c27cf2a7cad1c232b21328eb749165e7"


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


def verify_manifest(root, name=None):
    manifest = install_manifest_path(root) if name is None else root / name
    expected = manifest.read_text(encoding="utf-8").splitlines()
    actual = [f"{sha(file.read_bytes())}  {path}" for path, file in files(root).items() if file != manifest]
    if sorted(expected) != sorted(actual) or len(expected) != len(set(expected)):
        raise ValueError(f"Manifest does not match the complete file tree under {root}")
    return len(actual)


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


def archive_tree(root, output, wrapper="", *, install_manifest=None):
    paths = files(root)
    if install_manifest is not None and not install_manifest.is_relative_to(root):
        paths = {f"install/{name}": file for name, file in paths.items()}
        paths[EXTERNAL_INSTALL_MANIFEST.as_posix()] = install_manifest
    with zipfile.ZipFile(output, "x", compression=zipfile.ZIP_DEFLATED) as archive:
        for path, file in sorted(paths.items()):
            archive.write(file, f"{wrapper}/{path}" if wrapper else path)
    with zipfile.ZipFile(output) as archive:
        entries = [name.removeprefix(wrapper + "/") if wrapper else name for name in archive.namelist()]
        if archive.testzip() is not None or len(entries) != len(paths) or set(entries) != paths.keys():
            raise ValueError(f"Invalid archive tree for {output}")
        for path in entries:
            if sha(archive.read(f"{wrapper}/{path}" if wrapper else path)) != sha(paths[path].read_bytes()):
                raise ValueError(f"Archive bytes differ for {path}")
    return sha(output.read_bytes())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", required=True, type=Path)
    parser.add_argument("--candidate", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--prepare-only", action="store_true", help="Prepare exact candidate bytes without generating an archive.")
    args = parser.parse_args()
    baseline, candidate = args.baseline.resolve(), args.candidate.resolve()
    if baseline == candidate:
        parser.error("Use separate baseline and candidate production roots")
    args.out.mkdir(parents=True, exist_ok=True)
    artifact = args.out / (INSTALLER + ".zip")
    if artifact.exists():
        parser.error(f"Output already exists: {artifact}")
    verify_manifest(baseline)
    parent = json.loads((baseline / "MODPACK_VERSION.json").read_text())
    parent_sha = sha(source_inventory(baseline).encode())
    if parent["build"] != "R9_SMM_143_FIX_B17" or parent["source_sha256"] != parent_sha:
        raise ValueError("Unexpected baseline build or source fingerprint")
    version_path = candidate / "MODPACK_VERSION.json"
    version = json.loads(version_path.read_text(encoding="utf-8"))
    dependencies = version.get("local_components", {})
    for name, dependency in dependencies.items():
        if not dependency["installed"] or dependency["files_sha256"] != dependency_fingerprint(candidate / "mods" / name):
            raise ValueError(f"Assemble the private candidate with the pinned {name} input before finalization")
    inventory = source_inventory(candidate)
    source_sha = sha(inventory.encode())
    bfiles, cfiles = files(baseline), files(candidate)
    production = []
    for path in sorted(bfiles.keys() | cfiles.keys()):
        if not path.startswith("mods/") or path == MARKER:
            continue
        module = path.split("/")[1]
        if module in dependencies:
            continue
        before = bfiles[path].read_bytes() if path in bfiles else b""
        after = cfiles[path].read_bytes() if path in cfiles else b""
        if path in bfiles and path in cfiles and before == after:
            continue
        result = subprocess.run(
            ["git", "diff", "--no-index", "--numstat", "--",
             str(bfiles.get(path, "/dev/null")), str(cfiles.get(path, "/dev/null"))],
            capture_output=True, text=True,
        )
        if result.returncode != 1:
            raise RuntimeError(result.stderr)
        added, removed, _ = result.stdout.split("\t", 2)
        binary = added == "-" and removed == "-"
        added, removed = (0, 0) if binary else (int(added), int(removed))
        production.append(dict(path=path, module=module, added=added, removed=removed,
                               net=added - removed, binary=binary))
    marker = candidate / MARKER
    lines = marker.read_bytes().splitlines(keepends=True)
    end = b"\r\n" if lines[1].endswith(b"\r\n") else b"\n"
    text = f'if type(mod.info)=="function" then mod:info("NEXT68.1_SOURCE_ID release=SMARTFAMILY_NEXT68.1 source_sha256={source_sha} revision=18 build={BUILD}") end'
    marker.write_bytes(b"".join([lines[0], text.encode() + end, *lines[2:]]))
    manifest = install_manifest_path(candidate)
    manifest.parent.mkdir(parents=True, exist_ok=True)
    (manifest.parent / SOURCE_MANIFEST).write_text(inventory, encoding="utf-8", newline="")
    write_json(manifest.parent / SOURCE_FINGERPRINT, {
        "build": BUILD, "source_sha256": source_sha, "files": len(inventory.splitlines()),
        "scope": "all mods files; BetterInventory.lua line 2 release marker excluded",
        "parent_commit": PIN, "parent_source_sha256": parent_sha,
        "algorithm": "SHA-256 of sorted UTF-8 lines, lowercase SHA-256, two spaces, path, LF.",
    })
    version.pop("previous_candidate_sha256", None)
    version.update(
        release="Smart Family NEXT68.1 R9 SMM 1.4.3 B18 OFFLINE CANDIDATE (PARTIAL)",
        build=BUILD, revision=18, parent_revision=17, parent_build=parent["build"],
        parent_commit=PIN, this_installer_name=INSTALLER + ".zip",
        this_validation_name=VALIDATION + ".zip", install_root_preserved=INSTALLER,
        modified_modules=sorted({row["module"] for row in production}),
        live_verified=False, release_pass=False, release_gate="PARTIAL_NOT_RELEASE_APPROVED",
        verification_scope="Partial offline B18 candidate; see the paired validation evidence.",
        source_sha256=source_sha, parent_source_sha256=parent_sha, comparison_scope="DIRECT_B17_B18",
        source_identity_scope="Finalized candidate mods including local dependencies; release marker excluded.",
        functional_diff_scope="Direct B17 comparison, excluding separately pinned local dependencies.",
        functional_lua_files_changed=sum(row["path"].endswith(".lua") for row in production),
        functional_lines_added=sum(row["added"] for row in production),
        functional_lines_removed=sum(row["removed"] for row in production),
    )
    write_json(version_path, version)
    manifest = write_manifest(candidate)
    assert sha(source_inventory(candidate).encode()) == source_sha
    count = verify_manifest(candidate)
    identity = {
        "build": BUILD, "source_sha256": source_sha,
        "files": count + int(manifest.is_relative_to(candidate)), "production": production,
        "parent_commit": PIN, "local_components": dependencies,
    }
    if not args.prepare_only:
        identity["archive_sha256"] = archive_tree(candidate, artifact, INSTALLER, install_manifest=manifest)
        print(f"{artifact} {identity['archive_sha256']}")
    write_json(args.out / "candidate_identity.json", identity)


if __name__ == "__main__":
    main()
