import argparse
import re
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[2]
RESOURCE = ROOT / "sky_voice"
RUNTIME_DIRS = ("client", "compat", "config", "server", "shared", "ui")
VERSION_PATTERN = r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}"


def main():
    parser = argparse.ArgumentParser(description="Package a Sky Voice release.")
    parser.add_argument("version", help="The numeric release tag, such as 0.1.0")
    parser.add_argument("output", type=Path, help="Directory for the ZIP and its checksum")
    args = parser.parse_args()

    if not re.fullmatch(VERSION_PATTERN, args.version):
        parser.error("Use a MAJOR.MINOR.PATCH tag without a v prefix.")

    manifest = (RESOURCE / "fxmanifest.lua").read_text(encoding="utf-8")
    version = re.search(r"""^version[ \t]+["']([^"']+)["']""", manifest, re.MULTILINE)
    if not version or version[1] != args.version:
        parser.error(f"Tag {args.version} must match the version in fxmanifest.lua.")

    files = {"fxmanifest.lua": RESOURCE / "fxmanifest.lua", "LICENSE": ROOT / "LICENSE"}
    for folder in RUNTIME_DIRS:
        files.update(
            (path.relative_to(RESOURCE).as_posix(), path)
            for path in (RESOURCE / folder).rglob("*")
            if path.is_file() and not path.is_symlink() and path.suffix.lower() != ".md"
        )

    folders = "|".join(RUNTIME_DIRS)
    runtime_path = rf"""(?:{folders})/[^"'*?\r\n]+"""
    referenced = set(re.findall(rf"""["']({runtime_path})["']""", manifest))
    lazy_lua = re.compile(rf"""\bLoadVoiceModule\(["']({runtime_path})["']\)""")
    for path in files.values():
        if path.suffix == ".lua":
            referenced.update(lazy_lua.findall(path.read_text(encoding="utf-8-sig")))

    # The Node bootstrap loads the session only in TeamSpeak mode.
    referenced.add("server/teamspeak/session.js")
    missing = (referenced - files.keys()) | {name for name, path in files.items() if not path.is_file()}
    if missing:
        parser.error("Missing package files: " + ", ".join(sorted(missing)))

    args.output.mkdir(parents=True, exist_ok=True)
    archive_path = args.output / f"sky_voice-{args.version}.zip"
    with ZipFile(archive_path, "w") as archive:
        for name, path in sorted(files.items()):
            entry = ZipInfo(f"sky_voice/{name}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes(), ZIP_DEFLATED)

    digest = sha256(archive_path.read_bytes()).hexdigest()
    checksum_path = archive_path.with_suffix(".zip.sha256")
    checksum_path.write_text(f"{digest}  {archive_path.name}\n", encoding="ascii", newline="\n")
    print(archive_path)


if __name__ == "__main__":
    main()
