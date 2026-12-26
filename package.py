"""Build the installable Plasma widget package."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

root = Path(__file__).resolve().parent
target = root / "demo/local.knightly.plasmoid"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w") as package:
    package.writestr(ZipInfo("LICENSE"), (root / "LICENSE").read_bytes(), ZIP_DEFLATED)
    for path in [root / "metadata.json", *sorted((root / "contents").rglob("*"))]:
        if path.is_file() and path.suffix in {".qml", ".js", ".mjs", ".svg", ".LICENSE", ".json", ".xml"}:
            entry = ZipInfo(path.relative_to(root).as_posix())
            entry.external_attr = 0o100644 << 16
            package.writestr(entry, path.read_bytes(), ZIP_DEFLATED)
print(target)
