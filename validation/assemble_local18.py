"""Assemble a private B18 install from the checkout and the supplied Simple Assets ZIP."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile
from zipfile import ZipFile


def dependency_fingerprint(root):
    inventory = (
        f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.relative_to(root).as_posix()}\n"
        for path in root.rglob("*") if path.is_file()
    )
    return hashlib.sha256("".join(sorted(inventory)).encode()).hexdigest()


def assemble(source, archive_path, output):
    if output.exists():
        raise FileExistsError(output)
    if output.is_relative_to(source):
        raise ValueError("The local install must be outside the tracked install tree")
    version = json.loads((source / "MODPACK_VERSION.json").read_text(encoding="utf-8"))
    dependency = version["local_components"]["SimpleAssets"]
    if hashlib.sha256(archive_path.read_bytes()).hexdigest() != dependency["archive_sha256"]:
        raise ValueError("Simple Assets archive differs from the pinned input")

    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="b18-local-", dir=output.parent) as temp:
        staging = Path(temp) / "install"
        shutil.copytree(source, staging)
        mods = staging / "mods"
        local_mod = mods / "SimpleAssets"
        if local_mod.exists():
            raise FileExistsError(local_mod)
        with ZipFile(archive_path) as archive:
            # The pinned archive contains a single complete SimpleAssets tree.
            archive.extractall(mods)

        order_path = mods / "mod_load_order.txt"
        order = order_path.read_bytes()
        entry = rb"(?m)^InformationOverload(\r?\n)"
        if len(re.findall(entry, order)) != 1 or re.search(rb"(?m)^SimpleAssets\r?$", order):
            raise ValueError("Expected one InformationOverload line and no SimpleAssets entry")
        order = re.sub(entry, rb"SimpleAssets\1InformationOverload\1", order)
        active_mods = sum(bool(line.strip()) and not line.lstrip().startswith(b"--") for line in order.splitlines())
        order = order.replace(f"| {version['active_mods']} active mods |".encode(),
                              f"| {active_mods} active mods |".encode(), 1)
        order_path.write_bytes(order)

        dependency.update(installed=True, files_sha256=dependency_fingerprint(local_mod))
        version.update(active_mods=active_mods, mod_entries=version["mod_entries"] + 1,
                       physical_mod_folders=sum(path.is_dir() for path in mods.iterdir()),
                       lua_source_files=sum(path.is_file() for path in mods.rglob("*.lua")))
        (staging / "MODPACK_VERSION.json").write_text(json.dumps(version, indent=2) + "\n", encoding="utf-8")
        staging.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--simple-assets-zip", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    install = Path(__file__).resolve().parents[1] / "install"
    assemble(install, args.simple_assets_zip, args.out.resolve())


if __name__ == "__main__":
    main()
