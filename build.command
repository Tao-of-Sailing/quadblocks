#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
source scripts/env.sh
if [[ ! -f .build/next/lib/libgfxstream_backend.dylib ]]; then
    echo '请先运行 prepare.command 准备依赖。' >&2
    exit 1
fi
if pgrep -x QuadBlocksDesktop >/dev/null; then echo '请先退出独立版 QuadBlocks'; exit 1; fi
./Engine/build.sh
mkdir -p dist
tmp=$(mktemp -d .build/stage.XXXXXXXX)
trap 'python3 -c "import shutil, sys; shutil.rmtree(sys.argv[1])" "$tmp"' EXIT
app="$tmp/QuadBlocks.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
swiftc -target arm64-apple-macosx14.0 -O -whole-module-optimization -warnings-as-errors \
    App/*.swift Game/*.swift Model/*.swift Runtime/*.swift Runtime/Bridge/*.swift \
    -o "$app/Contents/MacOS/QuadBlocksDesktop"
cp .build/next/target/release/zjr "$app/Contents/MacOS/"
# Ship decoupled init (no embedded GPL-2.0-only virtio_mmio.ko) + first-launch bootstrap resources.
cp .build/next/init scripts/bootstrap.py \
   Model/worker.py Model/source.py Model/source.sha256 Model/weights.py Model/requirements.txt \
   Notices/*.txt LICENSE NOTICE BRAND_POLICY.md \
   "$app/Contents/Resources/"
cp App/Info.plist "$app/Contents/"
chmod -R a+rX "$app"
chmod 644 "$app/Contents/Info.plist" "$app/Contents/Resources/"*.{md,txt,py,sha256} "$app/Contents/Resources/LICENSE" "$app/Contents/Resources/NOTICE"
chmod 755 "$app/Contents/MacOS/QuadBlocksDesktop" "$app/Contents/MacOS/zjr" \
          "$app/Contents/Resources/init" "$app/Contents/Resources/bootstrap.py"
codesign --force --sign - --entitlements Engine/engine.entitlements "$app/Contents/MacOS/zjr"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
if [[ -f .build/next/virtio_mmio.ko ]]; then
    mkdir -p "$runtime"
    python3 -B scripts/bootstrap.py pack-boot --init .build/next/init --ko .build/next/virtio_mmio.ko --out "$runtime/boot.cpio"
    python3 -B -c '
from pathlib import Path
import sys
sys.path.insert(0, "scripts")
import bootstrap
Path(bootstrap.BOOT_STAMP).write_text(bootstrap.expected_boot_stamp(".build/next/init") + "\n", encoding="utf-8")
'
fi
rm -rf dist/QuadBlocks.app
ditto "$app" dist/QuadBlocks.app
codesign --verify --deep --strict dist/QuadBlocks.app
echo "已构建 $PWD/dist/QuadBlocks.app（瘦壳包，不含 virtio_mmio.ko、Android 镜像、APK 或模型权重）"
