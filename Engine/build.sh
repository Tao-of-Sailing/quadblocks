#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
source scripts/env.sh
dir="$PWD/.build/next"
export CARGO_PROFILE_RELEASE_STRIP=symbols
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=$CARGO_HOME=/cargo"$'\x1f'"--remap-path-prefix=$PWD=/quadblocks"$'\x1f'"--remap-path-prefix=$HOME=/builder"
cargo build --frozen --manifest-path "$manifest" --release -j 3
rustc --edition 2024 -O --target aarch64-unknown-linux-musl -C linker=rust-lld -C panic=abort -C strip=symbols \
    --remap-path-prefix="$PWD=/quadblocks" \
    --remap-path-prefix="$HOME=/builder" \
    Engine/Android/init.rs -o "$dir/init"
if [[ -f "$dir/virtio_mmio.ko" ]]; then
    python3 -B scripts/bootstrap.py pack-boot --init "$dir/init" --ko "$dir/virtio_mmio.ko" --out "$dir/boot.cpio"
fi
codesign --force -s - --entitlements Engine/engine.entitlements "$dir/target/release/zjr"
codesign --verify --strict "$dir/target/release/zjr"
