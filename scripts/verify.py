#!/usr/bin/env python3
"""Verify a detached source tree. Only the macOS controller tests use Swift."""
import ast
import hashlib
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
REQUIRED = """
README.md README.zh-CN.md LICENSE NOTICE BRAND_POLICY.md CONTRIBUTING.md SECURITY.md
docs/VALIDATION.md docs/media/four-android-windows.gif docs/assets/social-preview-quadblocks.png docs/assets/hero-quadblocks.jpg docs/assets/hero-quadblocks.zh-CN.jpg
THIRD_PARTY_NOTICES.md ASSET_PROVENANCE.md scripts/verify.py .gitignore
App/Info.plist App/App.swift App/Setup.swift App/Measurement.swift App/Screen.swift Game/Coordinator.swift Game/Reader.swift
Game/Plan.swift Game/Turn.swift Game/WindowPilot.swift Runtime/Device.swift Runtime/Engine.swift
Runtime/Bridge/AdbClient.swift Runtime/Bridge/ScrcpyServer.swift Runtime/Bridge/ScrcpySession.swift
Runtime/Bridge/FrameRenderer.swift Model/JevWorker.swift Model/worker.py Model/weights.py Model/source.py
Model/source.sha256 Model/requirements.txt Engine/Android/Cargo.lock Engine/Android/Cargo.toml
Engine/Android/dependencies.py Engine/Android/init.rs Engine/Android/src/main.rs Engine/Android/build.rs
Engine/Android/libkrun.patch Engine/Android/memory.c Engine/Android/net.c Engine/engine.entitlements
Engine/build.sh scripts/bootstrap.py scripts/disks.py scripts/env.sh scripts/environment.example.sh Tests/BlockTests.swift
Tests/WindowTests.swift Tests/TurnTests.swift Tests/Footprint.swift Tests/live.py Notices/Inquiline.txt
Notices/libkrun.txt doctor.command prepare.command build.command test.command
""".split()
SKIP = {".git", ".build", "dist", "__pycache__", ".venv"}
PRIVATE = re.compile(
    r"/(?:Users|home)/|(?<![A-Za-z0-9])[A-Z]:[\\/]|\.agents[/\\]skills|@(?:gmail|qq|163)\.com|we" + r"chat|微信" + "号",
    re.I,
)


def require(ok, message):
    if not ok:
        raise SystemExit("FAIL " + message)


def check_files():
    for name in REQUIRED:
        p = ROOT / name
        require(p.is_file() and p.stat().st_size > 0, name)
    for folder, dirs, files in os.walk(ROOT):
        base = Path(folder)
        dirs[:] = [d for d in dirs if d not in SKIP]
        for name in dirs + files:
            p = base / name
            rel = p.relative_to(ROOT).as_posix()
            require(not p.is_symlink(), "symlink " + rel)
            require(name not in {".DS_Store", ".agent-memory", "ANTIGRAVITY_HANDOFF.md", "SELF_CHECK.txt",
                                 "HANDOFF.md", ".env", "environment.local.sh"} and not PRIVATE.search(rel),
                    "private entry " + rel)
            require(p.suffix.lower() not in {".app", ".apk", ".log", ".raw", ".npz", ".pt", ".safetensors", ".zip"},
                    "local artifact " + rel)
            if p.is_dir() or p.suffix.lower() in {".png", ".jpg", ".webp", ".gif", ".mp4"}:
                continue
            text = p.read_text(encoding="utf-8")
            require(not text.startswith("\ufeff") and "\0" not in text and not PRIVATE.search(text), rel)
            if p.suffix == ".py":
                ast.parse(text, filename=rel)
            if p.suffix == ".md":
                for raw in re.findall(r"\]\(([^)\n]+)\)", text):
                    u = urlsplit(raw.strip("<>"))
                    if u.scheme in {"https", "http"} or not u.path:
                        continue
                    dest = (base / unquote(u.path)).resolve()
                    require(not u.scheme and not u.netloc and not u.path.startswith(("/", "~"))
                            and ROOT in dest.parents and dest.exists(), rel + " -> " + raw)
    print("PASS source inventory, UTF-8, privacy patterns, local links and Python syntax", flush=True)


def check_contract():
    config = plistlib.loads((ROOT / "App/Info.plist").read_bytes())
    name = config["CFBundleExecutable"]
    for path in ("build.command", "Tests/live.py"):
        require("MacOS/" + name in (ROOT / path).read_text(), path + " executable")
    engine = (ROOT / "Runtime/Engine.swift").read_text()
    disks = (ROOT / "scripts/disks.py").read_text()
    hashes = set(re.findall("[a-f0-9]{64}", engine))
    require(len(hashes) == 1 and hashes == set(re.findall("[a-f0-9]{64}", disks)), "APK digest mismatch")
    require("com.blockdrop.game" in engine and "versionCode=792 " in engine, "Android package")
    require("QB_RUN" in engine and "QB_RUN" in (ROOT / "Tests/live.py").read_text(), "test disk isolation")
    require("include_bytes!" not in (ROOT / "Engine/Android/init.rs").read_text(), "virtio_mmio must stay decoupled")
    require("QB_BOOT_CPIO" in engine and "QB_BOOT_CPIO" in (ROOT / "Engine/Android/src/main.rs").read_text(), "boot.cpio env wiring")
    require("(deny network*)" in (ROOT / "Model/JevWorker.swift").read_text(), "model network policy")
    manifests = (ROOT / "Model/source.sha256").read_text().splitlines()
    require(all(re.fullmatch(r"[0-9a-f]{64}\s+[\w./-]+", line) and ".." not in line and
                not line.split()[1].startswith("/") for line in manifests), "model manifest")
    require({"LICENSE","mso/infer.py"} <= {row.split()[1] for row in manifests}, "model sources")
    for filename, checksum in NOTICE_DIGESTS.items():
        require(hashlib.sha256((ROOT / filename).read_bytes()).hexdigest() == checksum, filename)
    print("PASS app entry point, APK pin, test disk contract, offline policy, upstream notices", flush=True)


NOTICE_DIGESTS = {
    "LICENSE": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
    "Notices/Inquiline.txt": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
    "Notices/libkrun.txt": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
}


def test_controller():
    if sys.platform != "darwin" or not shutil.which("swiftc"):
        print("SKIP native Swift tests (requires macOS and Swift)")
        return
    with tempfile.TemporaryDirectory() as tmp:
        target = Path(tmp) / "QuadBlocksTests"
        sources = sorted((ROOT / "Game").glob("*.swift")) + sorted((ROOT / "Tests").glob("*Tests.swift"))
        subprocess.run(["swiftc", "-warnings-as-errors", *sources, "-o", target], check=True)
        subprocess.run([target], check=True)


if __name__ == "__main__":
    check_files()
    check_contract()
    test_controller()
