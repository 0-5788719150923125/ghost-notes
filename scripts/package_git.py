#!/usr/bin/env python3
"""Put a standalone git for every desktop machine into the tree, for an export to carry inside its pack.

  python3 scripts/package_git.py                    # every machine a build is made for
  python3 scripts/package_git.py linux-x86_64       # only this one

Each build carries the git of its own machines alone (export_presets.cfg's filters), as data/carried/git-<machine>.zip; the app
unpacks it into user:// the first time it starts there (Provision.take_bundled). In a checkout there is none, and the app fetches
the whole release itself (the `git` row of Deps.FETCHED), as it also does later to keep it current.

What is carried is GitHub Desktop's own build (desktop/dugite-native, its newest release, checked against the SHA-256 GitHub
publishes for it) cut down to what the history and its backup run: git, the helper that speaks HTTPS, on Linux the certificates it
checks a host against (Windows and a Mac have their own), and on Windows the shell git starts its helpers with and the libraries
each of them names. Left out are the credential manager and its .NET runtime, LFS, Perl, translations and manuals. Git is GPLv2:
its license goes with it, and version.txt's release names the source it was built from.
"""

from __future__ import annotations

import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import struct
import sys
import tarfile
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "carried"
CACHE = ROOT / "build" / "tools" / "git"
LATEST = "https://api.github.com/repos/desktop/dugite-native/releases/latest"
MACHINES = {
    "linux-x86_64": "ubuntu-x64",
    "macos-arm64": "macOS-arm64",
    "macos-x86_64": "macOS-x64",
    "windows-x86_64": "windows-x64",
}
# What is kept of a Linux or Mac release; `git-remote-https` is a link to `git-remote-http`, carried under the one name git runs.
UNIX = {
    "bin/git": "bin/git",
    "libexec/git-core/git-remote-http": "libexec/git-core/git-remote-https",
    "ssl/cacert.pem": "ssl/cacert.pem",
}
NOTICE = """Git, as built by GitHub Desktop (https://github.com/desktop/dugite-native, release {tag}), cut down to the
programs Ghost Notes runs. Git is free software under the GNU General Public License, version 2:
https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt. Its source: https://github.com/git/git/tree/{source}
"""


def ask(url: str) -> bytes:
    headers = {"User-Agent": "ghost-notes-build", "Accept": "application/vnd.github+json"}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = f"Bearer {token}"
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=120) as answer:
        return answer.read()


def fetched(asset: dict) -> bytes:
    """The release's file, from the cache where it is there whole, checked against its published sum either way."""
    algorithm, _, want = str(asset.get("digest", "")).partition(":")
    if algorithm != "sha256" or not want:
        raise SystemExit(f"package_git: {asset['name']} has no published SHA-256")
    kept = CACHE / asset["name"]
    data = kept.read_bytes() if kept.is_file() else b""
    if hashlib.sha256(data).hexdigest() != want:
        data = ask(asset["browser_download_url"])
        if hashlib.sha256(data).hexdigest() != want:
            raise SystemExit(f"package_git: {asset['name']} does not match its published checksum")
        CACHE.mkdir(parents=True, exist_ok=True)
        kept.write_bytes(data)
    return data


def dlls_of(program: bytes) -> set[str]:
    """The libraries a Windows program names, from its import table (the PE format's own layout)."""
    pe = struct.unpack_from("<I", program, 0x3C)[0]
    sections, = struct.unpack_from("<H", program, pe + 6)
    optional, = struct.unpack_from("<H", program, pe + 20)
    head = pe + 24
    directories = head + (112 if struct.unpack_from("<H", program, head)[0] == 0x20B else 96)
    table = head + optional

    def at(rva: int) -> int:
        for i in range(sections):
            size, start, raw_size, raw = struct.unpack_from("<IIII", program, table + 40 * i + 8)
            if start <= rva < start + max(size, raw_size):
                return rva - start + raw
        return -1

    found: set[str] = set()
    # (the import table's rows are 20 bytes, its name's place at 12; the delayed one's 32, at 4)
    for directory, row, name_at in ((1, 20, 12), (13, 32, 4)):
        rva, = struct.unpack_from("<I", program, directories + 8 * directory)
        place = at(rva) if rva else -1
        while place >= 0:
            name, = struct.unpack_from("<I", program, place + name_at)
            if not name or at(name) < 0:
                break
            start = at(name)
            found.add(program[start : program.index(b"\0", start)].decode("ascii").lower())
            place += row
    return found


def windows_parts(files: dict[str, bytes]) -> dict[str, bytes]:
    """git, its HTTPS helper and the shell, with every library beside them that they or those libraries name."""
    home = next(p for p in files if re.fullmatch(r"[^/]+/bin/git\.exe", p) and not p.startswith(("usr/", "cmd/"))).split("/")[0]
    # (the HTTPS helper opens its libcurl as it runs, so no import table names it)
    queue = [f"{home}/bin/{p}" for p in ("git.exe", "git-remote-https.exe", "libcurl-4.dll")] + ["usr/bin/sh.exe"]
    out: dict[str, bytes] = {}
    beside = {p.lower(): p for p in files}
    while queue:
        path = queue.pop()
        if path in out:
            continue
        if path not in files:
            raise SystemExit(f"package_git: the Windows release has no {path}")
        out[path] = files[path]
        for dll in dlls_of(files[path]):
            near = beside.get(f"{PurePosixPath(path).parent}/{dll}".lower())
            if near:
                queue.append(near)
    return out


def parts_of(machine: str, data: bytes) -> dict[str, bytes]:
    files: dict[str, bytes] = {}
    windows = machine.startswith("windows")
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as archive:
        for member in archive:
            name = member.name.removeprefix("./")
            if member.isfile() and (windows or name in UNIX):
                files[name] = archive.extractfile(member).read()
    if windows:
        return windows_parts(files)
    out = {UNIX[name]: files[name] for name in files}
    need = {"bin/git", "libexec/git-core/git-remote-https"}
    if not need <= out.keys():
        raise SystemExit(f"package_git: the {machine} release has no {', '.join(sorted(need - out.keys()))}")
    return out


def main(machines: list[str]) -> None:
    for machine in machines:
        if machine not in MACHINES:
            raise SystemExit(f"package_git: no build is made for {machine}; there are {', '.join(MACHINES)}")
    release = json.loads(ask(LATEST))
    OUT.mkdir(parents=True, exist_ok=True)
    for machine in machines or list(MACHINES):
        pattern = re.compile(rf"dugite-native-v([0-9.]+)-[0-9a-f]+-{re.escape(MACHINES[machine])}\.tar\.gz")
        asset = next((a for a in release["assets"] if pattern.fullmatch(a["name"])), None)
        if asset is None:
            raise SystemExit(f"package_git: {release['tag_name']} has no build for {machine}")
        version = pattern.fullmatch(asset["name"]).group(1)
        parts = parts_of(machine, fetched(asset))
        parts["version.txt"] = (version + "\n").encode()
        source = "v" + version
        parts["LICENSE.txt"] = NOTICE.format(tag=release["tag_name"], source=source).encode()
        path = OUT / f"git-{machine}.zip"
        with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as bundle:
            for name in sorted(parts):
                info = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = (0o755 if name.startswith(("bin/", "libexec/")) else 0o644) << 16
                bundle.writestr(info, parts[name])
        print(f"package_git: git {version} for {machine}, {len(parts)} files, {path.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main(sys.argv[1:])
