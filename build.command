#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
source scripts/env.sh
if [[ ! -f .build/next/virtio_mmio.ko ]]; then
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
cp .build/next/boot.cpio Model/worker.py Notices/*.txt "$app/Contents/Resources/"
cp App/Info.plist "$app/Contents/"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto "$app" dist/QuadBlocks.app
codesign --verify --deep --strict dist/QuadBlocks.app
echo "已构建 $PWD/dist/QuadBlocks.app"
