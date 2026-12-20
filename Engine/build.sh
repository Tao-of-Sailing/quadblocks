#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
source scripts/env.sh
dir="$PWD/.build/next"
cargo build --frozen --manifest-path "$manifest" --release -j 3
rustc --edition 2024 -O --target aarch64-unknown-linux-musl -C linker=rust-lld -C panic=abort -C strip=none Engine/Android/init.rs -o "$dir/init"
(cd "$dir" && printf 'init\n' | cpio -o -H newc > boot.cpio)
codesign --force -s - --entitlements Engine/engine.entitlements "$dir/target/release/zjr"
codesign --verify --strict "$dir/target/release/zjr"
