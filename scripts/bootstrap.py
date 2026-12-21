#!/usr/bin/env python3
"""First-launch dependency checker and runtime preparer for QuadBlocks.

Standard library only. Keeps GPL-2.0-only kernel modules (virtio_mmio.ko),
Android system images, APKs, and model weights out of the distributed .app.
"""
import argparse
import ctypes
import hashlib
import json
import lzma
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tarfile
import tempfile

RUNTIME_DIR = Path.home() / "Library/Application Support/QuadBlocksStandalone"
MODEL_DIR = RUNTIME_DIR / "OmniJev"
DISKS_DIR = RUNTIME_DIR / "792"
BOOT_CPIO = RUNTIME_DIR / "boot.cpio"
BOOT_STAMP = RUNTIME_DIR / "boot.cpio.stamp"
APK_CACHE = RUNTIME_DIR / "blocks.apk"
SEED_CACHE = RUNTIME_DIR / "seed.raw"

INQUILINE_VERSION = "0.16.0"
VMLINUX_SHA256 = "d1619a37983ae1479277a1c795dece71eb299283ba63c8ca1cd8c3498e136309"
RPM_URL = "https://kojipkgs.fedoraproject.org/packages/kernel/7.2.7/200.fc44/aarch64/kernel-modules-core-7.2.7-200.fc44.aarch64.rpm"
RPM_SHA256 = "4205e38f14d775290b2276b03015210badd9923938f1df43f2af8294dd88fe1c"
VIRTIO_KO_SHA256 = "16f7acb55e77d07a054cbcea7da58aa24b3f47302b0cc79dbc605e9b8907d4fd"
APK_URL = "https://f-droid.org/repo/com.blockdrop.game_792.apk"
APK_SHA256 = "1a18027d5d1d25c2f82a718170c7e343f8eb1cc2fa6be854c0a221b686d639b3"

INQUILINE_REQUIRED_RES = (
    "vmlinux",
    "android-disk.json",
    "android-disk.xz",
    "disk-update.tar",
    "scrcpy-server",
    "libinquiline-frames.so",
    "vulkan/MoltenVK_icd.json",
)
INQUILINE_REQUIRED_FW = (
    "libslirp.0.dylib",
    "libgfxstream_backend.0.dylib",
)
MODEL_REQUIRED_FILES = (
    "env/bin/python3",
    "source/mso/mac.py",
    "base/model.safetensors-00001-of-00001.safetensors",
    "adapter/adapter_model.safetensors",
    "adapter/head.pt",
    "adapter/ord.pt",
    "adapter/new_tok_emb.pt",
)


def emit(message):
    print(message, flush=True)


def sha256_file(path):
    h = hashlib.sha256()
    with Path(path).open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def _pad4(data):
    rem = len(data) % 4
    return data + (b"\0" * (4 - rem) if rem else b"")


def _cpio_entry(name, data, mode, ino):
    name_bytes = name.encode("utf-8") + b"\0"
    header = (
        f"070701"
        f"{ino:08x}{mode:08x}{0:08x}{0:08x}"
        f"{1:08x}{0:08x}{len(data):08x}"
        f"{0:08x}{0:08x}{0:08x}{0:08x}"
        f"{len(name_bytes):08x}{0:08x}"
    ).encode("ascii")
    return _pad4(header + name_bytes) + _pad4(data)


def pack_boot_cpio(init_path, ko_path, out_path):
    """Write a deterministic SVR4 newc cpio archive containing init + virtio_mmio.ko."""
    init_bytes = Path(init_path).read_bytes()
    ko_bytes = Path(ko_path).read_bytes()
    if not init_bytes or not ko_bytes:
        raise SystemExit("init 或 virtio_mmio.ko 为空")
    archive = (
        _cpio_entry("init", init_bytes, 0o100755, 1)
        + _cpio_entry("virtio_mmio.ko", ko_bytes, 0o100644, 2)
        + _cpio_entry("TRAILER!!!", b"", 0, 3)
    )
    pad512 = len(archive) % 512
    if pad512:
        archive += b"\0" * (512 - pad512)
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_suffix(".cpio.part")
    tmp.write_bytes(archive)
    os.chmod(tmp, 0o600)
    tmp.replace(out)


def find_inquiline(override=None):
    candidates = []
    if override:
        candidates.append(Path(override))
    env_path = os.environ.get("QB_INQUILINE_APP")
    if env_path:
        candidates.append(Path(env_path))
    candidates.extend([
        Path("/Applications/Inquiline.app"),
        Path.home() / "Applications/Inquiline.app",
    ])
    seen = set()
    for app in candidates:
        key = str(app)
        if key in seen:
            continue
        seen.add(key)
        if (app / "Contents/Info.plist").is_file():
            return app
    return None


def inspect_inquiline(app):
    if app is None:
        return {"ok": False, "path": None, "version": None, "detail": "未找到 Inquiline.app（需要 0.16.0）"}
    contents = app / "Contents"
    try:
        info = plistlib.loads((contents / "Info.plist").read_bytes())
        version = str(info.get("CFBundleShortVersionString", ""))
    except Exception:
        return {"ok": False, "path": str(app), "version": None, "detail": "无法读取 Inquiline Info.plist"}
    if version != INQUILINE_VERSION:
        return {"ok": False, "path": str(app), "version": version, "detail": f"检测到版本 {version}，需要 {INQUILINE_VERSION}"}
    for rel in INQUILINE_REQUIRED_RES:
        if not (contents / "Resources" / rel).is_file():
            return {"ok": False, "path": str(app), "version": version, "detail": f"缺少 Resources/{rel}"}
    for rel in INQUILINE_REQUIRED_FW:
        if not (contents / "Frameworks" / rel).is_file():
            return {"ok": False, "path": str(app), "version": version, "detail": f"缺少 Frameworks/{rel}"}
    if not (contents / "MacOS/Inquiline Engine").is_file():
        return {"ok": False, "path": str(app), "version": version, "detail": "缺少 Inquiline Engine"}
    vmlinux_hash = sha256_file(contents / "Resources/vmlinux")
    if vmlinux_hash != VMLINUX_SHA256:
        return {"ok": False, "path": str(app), "version": version, "detail": "vmlinux 摘要与 0.16.0 锁定值不匹配"}
    return {"ok": True, "path": str(app), "version": version, "detail": "已就绪"}


def find_python313():
    for candidate in (
        shutil.which("python3.13"),
        "/Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13",
        "/opt/homebrew/bin/python3.13",
        "/usr/local/bin/python3.13",
    ):
        if candidate and Path(candidate).is_file() and os.access(candidate, os.X_OK):
            return candidate
    if sys.version_info[:2] == (3, 13):
        return sys.executable
    return None


def find_apksigner():
    env_signer = os.environ.get("APKSIGNER")
    if env_signer and Path(env_signer).is_file() and os.access(env_signer, os.X_OK):
        return env_signer
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT") or str(Path.home() / "Library/Android/sdk")
    for p in (
        Path(sdk) / "build-tools/35.0.0/apksigner",
        shutil.which("apksigner"),
    ):
        if p and Path(p).is_file() and os.access(p, os.X_OK):
            return str(p)
    return None


def expected_boot_stamp(init_path):
    return f"{sha256_file(init_path)}:{VIRTIO_KO_SHA256}"


def boot_cpio_ready(init_path):
    if not BOOT_CPIO.is_file():
        return False
    if init_path and Path(init_path).is_file():
        return BOOT_STAMP.is_file() and BOOT_STAMP.read_text(encoding="utf-8").strip() == expected_boot_stamp(init_path)
    return BOOT_CPIO.stat().st_size > 0


def disks_ready():
    return all((DISKS_DIR / str(i) / "disk.raw").is_file() for i in range(1, 5))


def model_ready():
    return all((MODEL_DIR / rel).is_file() for rel in MODEL_REQUIRED_FILES)


def resolve_status(inquiline_override=None, init_path=None):
    inq_app = find_inquiline(inquiline_override)
    inq = inspect_inquiline(inq_app)
    py313 = find_python313()
    signer = find_apksigner()
    free_gib = round(shutil.disk_usage(Path.home()).free / (2 ** 30), 1)
    boot_ok = boot_cpio_ready(init_path)
    disks_ok = disks_ready()
    model_ok = model_ready()
    return {
        "inquiline": inq,
        "python313": {"ok": bool(py313), "path": py313},
        "apksigner": {"ok": bool(signer), "path": signer},
        "free_space_gib": free_gib,
        "boot_cpio_ok": boot_ok,
        "disks_ok": disks_ok,
        "model_ok": model_ok,
        "all_ready": bool(inq["ok"] and boot_ok and disks_ok and model_ok),
        "runtime_dir": str(RUNTIME_DIR),
    }


def download(url, dest, expected_sha=None):
    part = dest.with_name(dest.name + ".part")
    subprocess.run(
        ["curl", "-fLsS", "--retry", "3", "--max-time", "1200", "-o", str(part), url],
        check=True,
    )
    if expected_sha and sha256_file(part) != expected_sha:
        part.unlink(missing_ok=True)
        raise SystemExit(f"校验失败：{dest.name}")
    part.replace(dest)


def prepare_kernel(init_path):
    if not init_path or not Path(init_path).is_file():
        raise SystemExit("缺少 init 二进制文件")
    RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
    if boot_cpio_ready(init_path):
        emit("boot.cpio 已就绪，跳过下载。")
        return
    emit("正在从 Fedora 官方源下载并校验 virtio_mmio.ko（kernel-modules-core-7.2.7-200.fc44）...")
    with tempfile.TemporaryDirectory(dir=RUNTIME_DIR) as tmp:
        rpm = Path(tmp) / "kernel-modules-core.rpm"
        download(RPM_URL, rpm, RPM_SHA256)
        emit("正在解包并校验 virtio_mmio.ko...")
        data = subprocess.check_output(
            ["tar", "-xOf", str(rpm), "./lib/modules/*/kernel/drivers/virtio/virtio_mmio.ko.xz"]
        )
        ko = Path(tmp) / "virtio_mmio.ko"
        ko.write_bytes(lzma.decompress(data))
        if sha256_file(ko) != VIRTIO_KO_SHA256:
            raise SystemExit("virtio_mmio.ko 摘要校验失败")
        pack_boot_cpio(init_path, ko, BOOT_CPIO)
        BOOT_STAMP.write_text(expected_boot_stamp(init_path) + "\n", encoding="utf-8")
    emit("boot.cpio 已在本地合成完成。")


def unpack_android_disk(res_dir, out_disk):
    index = json.loads((res_dir / "android-disk.json").read_bytes())
    with (res_dir / "android-disk.xz").open("rb") as source, out_disk.open("xb") as output:
        output.truncate(index["size"])
        for chunk in index["chunks"]:
            data = memoryview(lzma.decompress(source.read(chunk["packed"])))
            if len(data) != chunk["length"]:
                raise ValueError("系统镜像解压长度异常")
            for offset, size in chunk["extents"]:
                output.seek(offset)
                output.write(data[:size])
                data = data[size:]


def seed_android_disk(contents, disk, bridge_tar):
    res = contents / "Resources"
    script = (
        "mount -t devtmpfs dev /dev 2>/dev/null; "
        "tar -xf /dev/vdb -C / && sh /disk-update.sh && "
        "sed -i s/redroid_fps=60/redroid_fps=30/ /usr/local/bin/inquiline-android && "
        "mkdir -p /var/inquiline/data/local/tmp && "
        "tar -xf /dev/vdc -C /var/inquiline/data/local/tmp && echo QUAD-READY; "
        "sync; poweroff -f"
    )
    args = [
        str(contents / "MacOS/Inquiline Engine"),
        "-M", "virt,highmem=on,highmem-mmio-size=16G",
        "-accel", "hvf", "-cpu", "host", "-smp", "2", "-m", "1536",
        "-kernel", str(res / "vmlinux"),
        "-append", f'root=/dev/vda rw quiet console=ttyAMA0 init=/bin/sh -- -c "{script}"',
        "-drive", f"if=virtio,format=raw,file={disk}",
        "-drive", f"if=virtio,format=raw,readonly=on,file={res / 'disk-update.tar'}",
        "-drive", f"if=virtio,format=raw,readonly=on,file={bridge_tar}",
        "-nic", "none", "-display", "none", "-serial", "stdio", "-monitor", "none",
    ]
    result = subprocess.run(args, stdout=subprocess.PIPE, timeout=240, check=True)
    if b"QUAD-READY" not in result.stdout:
        raise RuntimeError(result.stdout[-800:].decode(errors="replace"))


def prepare_disks(inq_path):
    if disks_ready():
        emit("4 张独立 Android 15 虚拟盘已就绪，跳过制盘。")
        return
    RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
    DISKS_DIR.mkdir(parents=True, exist_ok=True)
    if shutil.disk_usage(RUNTIME_DIR).free < 20 * (2 ** 30):
        raise SystemExit("可用磁盘空间不足 20 GiB")
    if not APK_CACHE.is_file() or sha256_file(APK_CACHE) != APK_SHA256:
        emit("正在从 F-Droid 下载并校验 BlockDrop 1.0.82（792）...")
        download(APK_URL, APK_CACHE, APK_SHA256)
    signer = find_apksigner()
    if signer:
        emit("正在使用 apksigner 验证 APK 签名...")
        subprocess.run([signer, "verify", str(APK_CACHE)], check=True)
    else:
        emit("提示：未检测到 apksigner，已通过固定 SHA-256 校验 BlockDrop APK。")
    contents = Path(inq_path) / "Contents"
    res = contents / "Resources"
    missing = [DISKS_DIR / str(i) for i in range(1, 5) if not (DISKS_DIR / str(i) / "disk.raw").is_file()]
    emit("正在解压并离线初始化 Android 15 空白底盘...")
    with tempfile.TemporaryDirectory(dir=DISKS_DIR) as tmp:
        disk = Path(tmp) / "clean.raw"
        bridge = Path(tmp) / "bridge.tar"
        with tarfile.open(bridge, "w") as archive:
            archive.add(APK_CACHE, arcname="blocks.apk", recursive=False)
            archive.add(res / "scrcpy-server", arcname="inquiline-scrcpy-server.jar")
            archive.add(res / "libinquiline-frames.so", arcname="libinquiline-frames.so")
        unpack_android_disk(res, disk)
        seed_android_disk(contents, disk, bridge)
        clone = ctypes.CDLL(None, use_errno=True).clonefile
        if not SEED_CACHE.is_file():
            if clone(os.fsencode(disk), os.fsencode(SEED_CACHE), 0):
                raise SystemExit("无法创建空白测试模板（需要 APFS 卷）")
        for folder in missing:
            folder.mkdir(exist_ok=True)
            if folder.resolve() != folder or clone(os.fsencode(disk), os.fsencode(folder / "disk.raw"), 0):
                raise SystemExit(f"无法建立独立盘 {folder.name}")
            emit(f"已准备独立安卓盘 {folder.name}/4")


def prepare_model(resources_dir):
    if model_ready():
        emit("OmniJev 与 Qwen3.5-0.8B 本机环境已就绪，跳过下载。")
        return
    py313 = find_python313()
    if not py313:
        raise SystemExit("未找到 Python 3.13（请先从 python.org 或 Homebrew 安装 python@3.13）")
    res = Path(resources_dir)
    for name in ("requirements.txt", "source.py", "source.sha256", "weights.py"):
        if not (res / name).is_file():
            raise SystemExit(f"应用资源缺少 {name}")
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    venv_py = MODEL_DIR / "env/bin/python3"
    if not venv_py.is_file():
        emit("正在创建 OmniJev Python 3.13 虚拟环境...")
        subprocess.run([py313, "-m", "venv", str(MODEL_DIR / "env")], check=True)
    emit("正在安装固定版本 Python 依赖（PyTorch / Transformers 等，首次约 1 GB）...")
    subprocess.run(
        [str(venv_py), "-m", "pip", "install", "--quiet", "--disable-pip-version-check", "-r", str(res / "requirements.txt")],
        check=True,
    )
    subprocess.run([str(venv_py), "-m", "pip", "check"], check=True)
    emit("正在拉取并校验 OmniJev v1.1 推理源码（MPS 适配）...")
    subprocess.run([str(venv_py), "-B", str(res / "source.py"), str(MODEL_DIR)], check=True)
    emit("正在从 Hugging Face 下载并校验 Qwen3.5-0.8B 与 OmniJev-0.8B 权重（约 1.7 GB）...")
    subprocess.run([str(venv_py), "-B", str(res / "weights.py"), str(MODEL_DIR)], check=True)
    emit("本机模型准备完成。")


def main():
    os.umask(0o077)
    parser = argparse.ArgumentParser(description="QuadBlocks runtime bootstrap")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_status = sub.add_parser("status")
    p_status.add_argument("--inquiline")
    p_status.add_argument("--init")

    p_prep = sub.add_parser("prepare")
    p_prep.add_argument("--inquiline")
    p_prep.add_argument("--init")
    p_prep.add_argument("--resources")
    p_prep.add_argument("--only", choices=("all", "kernel", "disks", "model"), default="all")

    p_pack = sub.add_parser("pack-boot")
    p_pack.add_argument("--init", required=True)
    p_pack.add_argument("--ko", required=True)
    p_pack.add_argument("--out", required=True)

    args = parser.parse_args()
    if args.cmd == "pack-boot":
        pack_boot_cpio(args.init, args.ko, args.out)
        return
    if args.cmd == "status":
        print(json.dumps(resolve_status(args.inquiline, args.init), ensure_ascii=False))
        return

    resources = Path(args.resources) if args.resources else Path(__file__).resolve().parent
    init_path = Path(args.init) if args.init else (resources / "init")
    if args.only in ("all", "kernel"):
        prepare_kernel(init_path)
    if args.only in ("all", "disks"):
        inq = inspect_inquiline(find_inquiline(args.inquiline))
        if not inq["ok"]:
            raise SystemExit(f"Inquiline 检查未通过：{inq['detail']}")
        prepare_disks(inq["path"])
    if args.only in ("all", "model"):
        prepare_model(resources)
    emit("全部运行组件已准备就绪。")


if __name__ == "__main__":
    main()
