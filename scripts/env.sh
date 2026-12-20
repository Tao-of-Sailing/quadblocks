# All entry points start in the repository root.
umask 077
if [[ -z "${QB_INQUILINE_APP:-}" ]]; then
    for app_dir in /Applications "$HOME/Applications"; do
        if [[ -d "$app_dir/Inquiline.app" ]]; then
            QB_INQUILINE_APP="$app_dir/Inquiline.app"
            break
        fi
    done
fi
export QB_INQUILINE_APP="${QB_INQUILINE_APP:-}"
export PATH="$PWD/.build/tools/rust/bin:$PATH"
export CARGO_HOME="$PWD/.build/cargo" CARGO_TARGET_DIR="$PWD/.build/next/target"
export GFXSTREAM_PATH="$PWD/.build/next/lib" CARGO_PROFILE_RELEASE_STRIP=none
runtime="$HOME/Library/Application Support/QuadBlocksStandalone"
model="$runtime/OmniJev"
manifest=Engine/Android/Cargo.toml
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
signer="${APKSIGNER:-$sdk/build-tools/35.0.0/apksigner}"
if [[ ! -x $signer && -x .build/tools/android/apksigner ]]; then signer=.build/tools/android/apksigner; fi
