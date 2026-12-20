"""只在 .build/next 中取得固定版本的构建依赖。"""
import hashlib
import os
from pathlib import Path
import lzma
import shutil
import subprocess
import tempfile

here = Path(__file__).resolve().parent
out = here.parents[1] / '.build/next'
app = Path(os.environ['QB_INQUILINE_APP']) / 'Contents'
out.mkdir(parents=True, exist_ok=True)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def get(name, url, checksum):
    dest = out / name
    if not dest.exists():
        with tempfile.TemporaryDirectory(dir=out) as tmp:
            part = Path(tmp) / name
            subprocess.run(['curl', '-fsSL', '--retry', '3', '--max-time', '240', url, '-o', part], check=True)
            if sha(part) != checksum:
                raise SystemExit(f'{name} 校验失败')
            part.rename(dest)
    if sha(dest) != checksum:
        raise SystemExit(f'{dest} 版本不匹配')
    return dest


if sha(app / 'Resources/vmlinux') != 'd1619a37983ae1479277a1c795dece71eb299283ba63c8ca1cd8c3498e136309':
    raise SystemExit('内核与 virtio_mmio 版本不匹配，请检查 Inquiline 0.16.0')

krun = get('release.tar.gz',
           'https://codeload.github.com/libkrun/libkrun/tar.gz/35010041be248e17d662730b1869d249151918e2',
           '403b1b3c7a4a7727c8eca1514f8c2fa04531d185ac391076fbb50d3fdcef1080')
patch = here / 'libkrun.patch'
src = out / 'libkrun-main'
key = sha(krun) + sha(patch)
if not (src / '.zjr').exists() or (src / '.zjr').read_text() != key:
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        new = Path(tmp) / 'src'
        new.mkdir()
        subprocess.run(['tar', '-xzf', krun, '--strip-components', '1', '-C', new], check=True)
        subprocess.run(['patch', '-p1', '-i', patch], cwd=new, check=True)
        (new / '.zjr').write_text(key)
        if src.exists():
            shutil.rmtree(src)
        new.rename(src)

get('libslirp.h', 'https://gitlab.freedesktop.org/slirp/libslirp/-/raw/v4.9.7/src/libslirp.h',
    '2c95e3ae9780c1fdc9f6558f07d6d85a218c7f1342a0a36e44d653da37e41832')
(out / 'libslirp-version.h').write_text('/* Version 4.9.7, only the public ABI is used. */\n')
lib = out / 'lib/libgfxstream_backend.dylib'
lib.parent.mkdir(exist_ok=True)
if lib.is_symlink():
    lib.unlink()
lib.symlink_to(app / 'Frameworks/libgfxstream_backend.0.dylib')
rpm = get('kernel-modules-core.rpm',
          'https://kojipkgs.fedoraproject.org/packages/kernel/7.2.7/200.fc44/aarch64/kernel-modules-core-7.2.7-200.fc44.aarch64.rpm',
          '4205e38f14d775290b2276b03015210badd9923938f1df43f2af8294dd88fe1c')
driver = out / 'virtio_mmio.ko'
if not driver.exists():
    data = subprocess.check_output(['tar', '-xOf', rpm, './lib/modules/*/kernel/drivers/virtio/virtio_mmio.ko.xz'])
    driver.write_bytes(lzma.decompress(data))
if sha(driver) != '16f7acb55e77d07a054cbcea7da58aa24b3f47302b0cc79dbc605e9b8907d4fd':
    raise SystemExit('virtio_mmio 驱动校验失败')
