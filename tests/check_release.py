"""Verify the tagged download and upgrade it in an isolated Plasma profile."""
import json
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
DOWNLOAD = "demo/local.knightly.plasmoid"
APPLET = "local.knightly"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def release_tags():
    tags = git("tag", "--merged", "HEAD", "--sort=-version:refname").decode().splitlines()
    tags = [tag for tag in tags if re.fullmatch(r"v\d+\.\d+\.\d+", tag)]
    if os.getenv("GITHUB_REF_TYPE") == "tag":
        tag = os.environ["GITHUB_REF_NAME"]
        require(tag in tags and git("rev-parse", tag + "^{}") == git("rev-parse", "HEAD"),
                f"Expected a vX.Y.Z tag pointing to HEAD, got {tag}")
        tags = tags[tags.index(tag):]
    require(len(tags) >= 2, "Need two release tags. Fetch the full Git history and tags.")
    return tags[0], tags[1]


def verify_package(path, tag):
    files = git("ls-tree", "-r", "--name-only", "-z", tag, "--",
                "LICENSE", "metadata.json", "contents").decode().split("\0")[:-1]
    with ZipFile(path) as archive:
        names = archive.namelist()
        require(sorted(names) == sorted(files),
                f"{tag}: missing, extra or duplicate package entries: {set(names) ^ set(files)}")
        plugin = json.loads(archive.read("metadata.json"))["KPlugin"]
        require(plugin["Id"] == APPLET and "v" + plugin["Version"] == tag,
                f"{tag}: unexpected package ID or version: {plugin['Id']} {plugin['Version']}")
        for name in files:
            require(archive.read(name) == git("show", f"{tag}:{name}"),
                    f"{tag}: package differs from source at {name}")
    print(f"{tag}: verified {len(files)} files")


def verify_upgrade(profile, old, new):
    env = os.environ.copy()
    for key in ("DATA_HOME", "CONFIG_HOME", "CACHE_HOME", "RUNTIME_DIR", "STATE_HOME"):
        directory = profile / key
        directory.mkdir(mode=0o700)
        env["XDG_" + key] = str(directory)
    installed = profile / "DATA_HOME/plasma/plasmoids" / APPLET
    for action, package in [("--install", old), ("--upgrade", new)]:
        subprocess.run(["kpackagetool6", "--type", "Plasma/Applet", action, str(package)],
                       env=env, check=True)
        with ZipFile(package) as archive:
            actual = {p.relative_to(installed).as_posix() for p in installed.rglob("*") if p.is_file()}
            require(actual == set(archive.namelist()), f"{action}: unexpected installed file list")
            for name in actual:
                require((installed / name).read_bytes() == archive.read(name),
                        f"{action}: installed file differs at {name}")


def main():
    current, previous = release_tags()
    with TemporaryDirectory() as tmp:
        profile = Path(tmp)
        old = profile / "previous.plasmoid"
        new = profile / "current.plasmoid"
        old.write_bytes(git("show", f"{previous}:{DOWNLOAD}"))
        new.write_bytes(git("show", f"{current}:{DOWNLOAD}"))
        verify_package(old, previous)
        verify_package(new, current)
        verify_upgrade(profile, old, new)
        print(f"Upgrade verified: {previous} -> {current}")


if __name__ == "__main__":
    try:
        main()
    except (Exception, SystemExit) as error:
        if os.getenv("GITHUB_ACTIONS"):
            print(f"::error::{str(error).splitlines()[0]}")
        raise
