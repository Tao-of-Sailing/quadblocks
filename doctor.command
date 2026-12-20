#!/bin/zsh
set -eu
cd "${0:A:h}"
source scripts/env.sh
bad=0
missing() { echo "缺少或不兼容 · $1" >&2; bad=1; }
[[ $(uname -m) == arm64 && $(sw_vers -productVersion | cut -d. -f1) -ge 14 ]] || missing "Apple Silicon / macOS 14+"
for tool in swiftc clang codesign rustc cargo patch cpio curl python3.13 sandbox-exec; do
    command -v "$tool" >/dev/null || missing "$tool"
done
swiftc --version >/dev/null 2>&1 || missing 'Xcode Command Line Tools'
rustlib=$(rustc --print target-libdir --target aarch64-unknown-linux-musl 2>/dev/null || true)
[[ -d "$rustlib" ]] || missing 'rustup target add aarch64-unknown-linux-musl'
[[ -x "$signer" ]] && "$signer" version >/dev/null 2>&1 || missing "Android SDK Build Tools 35.0.0 和 Java（或设置 APKSIGNER）"
base="$QB_INQUILINE_APP/Contents"
[[ $(plutil -extract CFBundleShortVersionString raw "$base/Info.plist" 2>/dev/null) == 0.16.0 ]] || missing 'Inquiline 0.16.0'
for file in vmlinux android-disk.json android-disk.xz disk-update.tar scrcpy-server libinquiline-frames.so vulkan/MoltenVK_icd.json; do
    [[ -r "$base/Resources/$file" ]] || missing "$file"
done
for file in libslirp.0.dylib libgfxstream_backend.0.dylib; do
    [[ -r "$base/Frameworks/$file" ]] || missing "$file"
done
[[ -x "$base/MacOS/Inquiline Engine" ]] || missing 'Inquiline Engine'
[[ ! -L "$runtime" && ! -L "$model" ]] || missing '独立数据目录不能使用符号链接'
if [[ ! -f .build/seed.raw ]]; then
    [[ $(df -k "$HOME" | awk 'END{print $4}') -ge 20971520 ]] || missing '20 GiB 可用空间'
fi
(( bad == 0 )) || exit 1
echo "基础依赖检查通过。首次运行请执行 prepare.command。"
