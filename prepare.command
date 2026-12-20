#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
source scripts/env.sh
./doctor.command
mkdir -p .build "$model"
apk=.build/blocks.apk
if [[ ! -f $apk ]]; then
    curl --retry 3 --max-time 180 -fsSL https://f-droid.org/repo/com.blockdrop.game_792.apk -o "$apk.part"
    mv "$apk.part" "$apk"
fi
"$signer" verify "$apk"
python3.13 -B Engine/Android/dependencies.py
cargo fetch --locked --manifest-path "$manifest" --target aarch64-apple-darwin
[[ -x "$model/env/bin/python3" ]] || python3.13 -m venv "$model/env"
python="$model/env/bin/python3"
"$python" -m pip install --quiet --disable-pip-version-check -r Model/requirements.txt
"$python" -m pip check
"$python" -B Model/source.py "$model"
"$python" -B Model/weights.py "$model"
python3.13 -B scripts/disks.py
echo "独立环境已准备好，可离线运行 build.command。"
