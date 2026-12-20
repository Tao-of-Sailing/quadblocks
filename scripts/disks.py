"""只从原始镜像制作专用空盘，不读取游戏账号或缓存。"""
import ctypes
import hashlib
import os
from pathlib import Path
import shutil
import sys
import tarfile
import tempfile

import json
import lzma
import subprocess

CONTENTS = Path(os.environ['QB_INQUILINE_APP']) / 'Contents'
RES = CONTENTS / 'Resources'
def unpack(disk):
    index = json.loads((RES / 'android-disk.json').read_bytes())
    with (RES / 'android-disk.xz').open('rb') as source, disk.open('xb') as output:
        output.truncate(index['size'])
        for chunk in index['chunks']:
            data = memoryview(lzma.decompress(source.read(chunk['packed'])))
            if len(data) != chunk['length']:
                raise ValueError('系统镜像解压长度异常')
            for offset, size in chunk['extents']:
                output.seek(offset)
                output.write(data[:size])
                data = data[size:]


def seed(disk, files):
    # 只修改尚未启动 Android 的新盘。数据位于客户机 ext4 内，不共享宿主机目录。
    script = ('mount -t devtmpfs dev /dev 2>/dev/null; '
              'tar -xf /dev/vdb -C / && sh /disk-update.sh && '
              "sed -i s/redroid_fps=60/redroid_fps=30/ /usr/local/bin/inquiline-android && "
              'mkdir -p /var/inquiline/data/local/tmp && '
              'tar -xf /dev/vdc -C /var/inquiline/data/local/tmp && echo QUAD-READY; '
              'sync; poweroff -f')
    args = [CONTENTS / 'MacOS/Inquiline Engine', '-M', 'virt,highmem=on,highmem-mmio-size=16G',
            '-accel', 'hvf', '-cpu', 'host', '-smp', '2', '-m', '1536', '-kernel', RES / 'vmlinux',
            '-append', f'root=/dev/vda rw quiet console=ttyAMA0 init=/bin/sh -- -c "{script}"',
            '-drive', f'if=virtio,format=raw,file={disk}',
            '-drive', f'if=virtio,format=raw,readonly=on,file={RES / "disk-update.tar"}',
            '-drive', f'if=virtio,format=raw,readonly=on,file={files}',
            '-nic', 'none', '-display', 'none', '-serial', 'stdio', '-monitor', 'none']
    result = subprocess.run(args, stdout=subprocess.PIPE, timeout=240, check=True)
    if b'QUAD-READY' not in result.stdout:
        raise RuntimeError(result.stdout[-800:].decode(errors='replace'))


os.umask(0o077)
home = Path.home() / 'Library/Application Support/QuadBlocksStandalone'
home = home/'792'
home.mkdir(exist_ok=True, parents=True)
apk = Path(__file__).resolve().parents[1]/'.build/blocks.apk'
if hashlib.sha256(apk.read_bytes()).hexdigest() != "1a18027d5d1d25c2f82a718170c7e343f8eb1cc2fa6be854c0a221b686d639b3":
    sys.exit("BlockDrop 792 文件校验失败")
if home.resolve() != home:
    sys.exit('方块目录不可重定向')
template = apk.parent/'seed.raw'
missing = [home / str(i) for i in range(1, 5) if not (home / str(i) / 'disk.raw').exists()]
if not missing and template.exists():
    sys.exit(0)
if shutil.disk_usage(home).free < 20 * 2**30:
    sys.exit('请预留 20 GiB')
with tempfile.TemporaryDirectory(dir=home) as tmp:
    disk, files = Path(tmp) / 'clean.raw', Path(tmp) / 'bridge.tar'
    with tarfile.open(files, 'w') as archive:
        archive.add(apk, arcname='blocks.apk', recursive=False)
        archive.add(RES/'scrcpy-server', arcname='inquiline-scrcpy-server.jar')
        archive.add(RES/'libinquiline-frames.so', arcname='libinquiline-frames.so')
    unpack(disk)
    seed(disk, files)
    clone = ctypes.CDLL(None, use_errno=True).clonefile
    if not template.exists():
        if clone(os.fsencode(disk), os.fsencode(template), 0):
            sys.exit('无法建立测试底盘')
    for folder in missing:
        folder.mkdir(exist_ok=True)
        if folder.resolve() != folder or clone(os.fsencode(disk), os.fsencode(folder/'disk.raw'), 0):
            sys.exit('无法建立独立盘 ' + folder.name)
        print('已准备独立方块盘', folder.name)
