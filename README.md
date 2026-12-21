<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-light.png" />
    <img alt="quadblocks · 航道 Tao.S" src="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-light.png" width="100%" />
  </picture>
</p>

# quadblocks

**I just wanted to keep a few mobile game accounts open side by side on my Mac. The multi-instance apps I tried felt clunky and sluggish, so I wired up my own.**

With modest ambitions for now, it turned into **QuadBlocks**: four independent Android 15 VMs running on one Apple Silicon Mac, played window by window by a single local OmniJev model (with a geometric planner) running four rounds of **BlockDrop**. Daily inference runs offline with zero cloud API tokens. Come take a look.

[Validation](docs/VALIDATION.md) · [Third-Party Notices](THIRD_PARTY_NOTICES.md) · [Asset Provenance](ASSET_PROVENANCE.md) · [Brand Policy](BRAND_POLICY.md) · [Releases](https://github.com/Tao-of-Sailing/quadblocks/releases)

[![航道 Tao.S](https://img.shields.io/badge/%E8%88%AA%E9%81%93-Tao.S-C88A3B?style=flat-square&labelColor=1D2F38)](https://github.com/Tao-of-Sailing)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-586B72?style=flat-square&labelColor=1D2F38)](LICENSE)
[![macOS arm64](https://img.shields.io/badge/macOS-14%2B_arm64_target-5C95A8?style=flat-square&labelColor=1D2F38)](#quickstart-macos)
[![Stack](https://img.shields.io/badge/Swift_%2B_Rust_%2B_Python-source--only-5C95A8?style=flat-square&labelColor=1D2F38)](#what-you-provide-vs-what-you-get)
[![Android](https://img.shields.io/badge/VMs-4%C3%97_Android_15-5C95A8?style=flat-square&labelColor=1D2F38)](#how-it-works)

**English** | [简体中文](README.zh-CN.md)

---

![QuadBlocks editorial overview pairing the 2x2 Android preview with the hybrid control loop and thin-app architecture](docs/assets/hero-quadblocks.jpg)

![Early QuadBlocks build running four independent Android VMs playing BlockDrop side by side](docs/media/four-android-windows.gif)

*5-second 1× recording from an early hybrid build titled `四窗方块` (Simplified Chinese UI), trimmed from original `01:09.000–01:14.000` to clip `00:00–00:05` (`800×894`, 60 frames, silent; separate from the 2026-12-20 verification run). Across these 5 seconds, verified drop counts move independently (`01`: 102→104, `02`: 104→106 / `Lines 3→4`, `03`: 92→93 / `Lines 5→6`, `04`: 98→100 / `Lines 5→6`). **BlockDrop** gameplay visuals belong to their upstream rights holders and are outside this repo's Apache-2.0 license. The desktop app UI in `v1.0` is Simplified Chinese. A `1600×1788` MP4 of the same clip is attached to [Release v1.0.0](https://github.com/Tao-of-Sailing/quadblocks/releases/tag/v1.0.0).*

---

## Why I Built This

I recently wanted to keep a few mobile game accounts open side by side on my Mac. None of the Android multi-instance apps I tried felt great to use, and they felt sluggish on my machine — so I wired together four isolated VMs on top of **Inquiline** and **libkrun**, each with its own disk, native frame stream, and input socket.

Once four windows were up, I threw in one local **OmniJev** worker (paired with a geometric planner and fast-solver fallback) to play four boards of open-source **BlockDrop** at once — partly for fun, and partly as a visual check for per-window control and instant manual takeover. It is still an early, narrow prototype; feedback and ideas are welcome.

## Highlights

1. **Four isolated Android VMs via Rust / `libkrun`:** Each slot owns its own virtual disk, native `576×1024` frame stream, input socket, and disk lock.
2. **One local OmniJev process, four independent boards:** A single local Python worker polls pending windows round-robin and scores geometric candidates over local pipes, with zero cloud tokens for daily inference.
3. **Verified execution & instant human takeover:** Every landing is read back from the frame before counting; stale replies from previous sessions or takeovers are dropped. Hand any single window back to manual control while the other three keep playing, or hit `Esc` / `⌘.` to stop the assistant with all VMs still live.

## How It Works

```text
4× Android VMs (576×1024 native frames, separate disk & input socket per slot)
        │
        ▼
  Game/Reader.swift  ──►  Game/Plan.swift (top 1–2 candidates by holes, bumpiness, height, clears)
        │
        ▼
  Game/Coordinator.swift (round-robin queue) ──► 1× local OmniJev worker (sandbox-exec: deny network*)
        │                                             ▲ falls back to geometric fast-solver if
        ▼                                             │ queue > 5.5s, top row ≥ 9, or model abstains
  Game/Turn.swift & WindowPilot.swift (checks session/takeover epoch, sends keys, verifies landing)
```

- **Hybrid control:** Geometry generates and filters candidate placements; OmniJev chooses among candidates or approves a single candidate (both count toward `Jev`). If the model abstains, the queue waits past `5.5 s`, or the active piece sits at top row `≥ 9`, the controller falls back to the geometric fast-solver. A worker exit stops the assistant.
- **Game target:** Built for **BlockDrop 1.0.82** (`versionCode 792`) in its default light layout.

## What You Provide vs. What You Get

This is a **source-only** repository. Prebuilt `.app` bundles, APKs, Android images, virtual disks, and model weights are excluded from Git and Releases.

Daily four-VM execution runs on our custom Rust / `libkrun` engine (`zjr`). **Inquiline 0.16.0** is still required locally so QuadBlocks can reuse its Android 15 disk image, Linux kernel, and MoltenVK / gfxstream / slirp libraries in place (plus a one-time offline disk initialization) without rebundling third-party binaries.

| You Provide Locally | Included in This Repo |
| --- | --- |
| Apple Silicon Mac (`macOS 14+` build target), APFS, `≥ 20 GiB` free space (`32 GiB` RAM tested) | Swift/AppKit app (`App/`), controller & reader (`Game/`), runtime orchestration & Inquiline bridge (`Runtime/`) |
| **Inquiline 0.16.0** installed in `/Applications` or `~/Applications` (custom path via `scripts/environment.example.sh`) | Rust virtualization engine wrapper & `libkrun` patch (`Engine/`) |
| Xcode Command Line Tools, Python 3.13, Java, Android SDK Build Tools 35.0.0 (`apksigner`), Rust toolchain (`aarch64-unknown-linux-musl` target) | Offline model worker, pinned source manifest & macOS sandbox wrapper (`Model/`) |
| Initial internet connection for `./prepare.command` (fetches pinned `libkrun`, Fedora `virtio_mmio.ko`, F-Droid BlockDrop APK, Python packages, and OmniJev / Qwen3.5-0.8B weights) | Portable verifier, unit tests, temporary-disk four-VM test runner (`scripts/`, `Tests/`), and `Apache-2.0` legal notices |

## Quickstart (macOS)

### Option 1: Thin App Pre-release (`v1.1.0-preview.1`, Ad-hoc Signed)

Download **[`quadblocks-1.1.0-preview.1-macos-arm64-adhoc.zip`](https://github.com/Tao-of-Sailing/quadblocks/releases/tag/v1.1.0-preview.1)** (`1.5 MB` download / `4.2 MB` app) and its `.sha256` manifest. The bundle contains only the Swift/AppKit shell, Rust `zjr` engine, decoupled `init`, and bootstrap scripts — no `virtio_mmio.ko`, Android image, APK, or model weights.

1. Verify checksum (`shasum -a 256 -c quadblocks-1.1.0-preview.1-macos-arm64-adhoc.zip.sha256`), unzip, and move `QuadBlocks.app` to `/Applications`.
2. Because this preview uses a local ad-hoc signature without Apple notarization, macOS Gatekeeper will warn on first launch: click **Cancel**, open **System Settings → Privacy & Security**, and click **Open Anyway** (keep Gatekeeper enabled).
3. On first launch, the setup window checks **Inquiline 0.16.0** and **Python 3.13**, then downloads and verifies `virtio_mmio.ko` (packing `boot.cpio` locally), **BlockDrop 792**, four isolated Android 15 disks, and **OmniJev / Qwen3.5-0.8B** (~2.7 GB) into `~/Library/Application Support/QuadBlocksStandalone/`. *(Fresh-Mac end-to-end UI setup flow is not yet tested on a second clean machine.)*

### Option 2: Build from Source

#### 1. Portable Source Check (Any OS with Python 3)

Checks manifest files, UTF-8 without BOM, privacy patterns, relative links, Python syntax, SHA-256 pins, and upstream notice digests. On macOS with Swift it also compiles and runs controller unit tests without downloading models or booting Android.

**Bash / Zsh**

```bash
python3 scripts/verify.py
```

**PowerShell**

```powershell
python scripts/verify.py
```

*(Non-macOS environments run static checks only; Windows and Linux cannot build or launch the macOS app.)*

#### 2. Prepare, Test, Build & Launch

**Bash / Zsh (macOS)**

```bash
./doctor.command
./prepare.command
./test.command
./build.command
open dist/QuadBlocks.app
```

**PowerShell on macOS**

```powershell
zsh ./doctor.command
zsh ./prepare.command
zsh ./test.command
zsh ./build.command
open ./dist/QuadBlocks.app
```

- Using a custom Inquiline or Android SDK location? Copy `scripts/environment.example.sh`, export overrides in your shell, and launch `./dist/QuadBlocks.app/Contents/MacOS/QuadBlocksDesktop` from that same terminal to inherit environment variables.
- Using `rustup`? Run `rustup target add aarch64-unknown-linux-musl` first. The tested toolchain is Rust `1.100.1` (edition 2024, `File.try_lock`).
- `./prepare.command` requires network access once to download and verify dependencies; subsequent builds work offline.
- Built bundles use a local **ad-hoc** signature (`codesign --sign -`) without Apple notarization.

#### 3. Disposable Four-VM Acceptance Test

```bash
python3.13 Tests/live.py
```

Clones the prepared blank template onto four temporary APFS disks under `/tmp`, launches `--measure`, logs 6-process physical footprint every ~5 s, and cleans up the temporary disks on exit.

## Controls & Local Storage

| Action | Behavior |
| --- | --- |
| Launch app | Boots four Android VMs sequentially; assistant starts paused. Failed slots can be retried individually |
| `Jev 四路接管` | Activates assistant control on all four windows (game continues while the model loads) |
| Single-window toggle / click board | Switches one window between assistant and manual control (`←`/`→` move, `X` rotate, `Space` hard drop) |
| `自动再来` | Auto-replay on game over (enabled by default) |
| `Esc` or `⌘.` | Stops issuing new assistant actions while keeping VMs and gravity running |
| `⌘Q` | Saves state and shuts down VMs cleanly before exit |
| Menu bar → `关于 QuadBlocks` / `许可与说明` | Opens offline version, license, and bundled third-party notice summary |

Persistent disks live under `~/Library/Application Support/QuadBlocksStandalone/792/{1..4}`, with the model environment under `OmniJev`. Avoid opening the same disk from two instances simultaneously.

## Verification Snapshot

- **Measured run:** Passed isolated temporary-disk 4-VM acceptance on Apple M5 / `32 GiB` / macOS `26.6` — `52` verified drops (`25` Jev + `27` fast-solver), `14` clears, `196 ms` median subsequent model reply, and `16.06 GB` peak 6-process physical footprint sample.
- **Current scope:** Hybrid control prototype built for BlockDrop (single-model round-robin + geometric planner and fast-solver), scoped away from general phone automation. Presentation callback count reported `0`, so effective display FPS remains unmeasured.
- **Untested:** Fresh cacheless second Mac, `macOS 14` minimum OS target, RAM below `32 GiB`, long-duration stability, full manual input sweep, Developer ID signing, and Apple notarization.

Full per-window tables, earlier baseline, and reproduction commands live in [docs/VALIDATION.md](docs/VALIDATION.md).

## Acknowledgements

This little experiment stands on the shoulders of upstream open-source projects: special thanks to **[Inquiline](https://github.com/inquiline-app/inquiline)** (Apache-2.0) for the macOS Android 15 base image, bridge protocol, and runtime reference, as well as **[libkrun](https://github.com/libkrun/libkrun)**, **[OmniJev](https://github.com/tinnel123666888/OmniJev)** ([project site](https://omnijev.net/) · [OmniJev-0.8B adapter](https://huggingface.co/tinnel123/OmniJev-0.8B), Beijing Zhongguancun Academy, Institute of Automation of the Chinese Academy of Sciences, and Zevo) / **[Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B)**, and the open-source game **[BlockDrop](https://github.com/brandonp2412/BlockDrop)**. Full dependency and license details are documented in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## License, Brand Marks & Notices

- **Original code, scripts & docs ([LICENSE](LICENSE) · [NOTICE](NOTICE)):** **Apache License 2.0** (`Copyright 2026 Tao-of-Sailing (航道 Tao.S)`). Adapted upstream files in `Runtime/Bridge/` (Inquiline 0.16.0) and `Engine/Android/libkrun.patch` (libkrun 2.0.0) remain **Apache-2.0**.
- **Brand policy ([BRAND_POLICY.md](BRAND_POLICY.md)):** `航道 Tao.S` / `Tao.S` names, `L1`, `Z1`, banners, and social preview branding remain All Rights Reserved under Apache-2.0 Section 6. Modified public forks should choose a distinct name and remove official brand marks.
- **Third-party & media boundaries:** See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) (build/prepare dependencies including `tqdm` `MPL-2.0 AND MIT`, `magma-gpu` notice gap, `winapi-*-gnu` target lock note, `OmniJev` upstream notice difference, and `SIL OFL 1.1` font credits) and [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md) (BlockDrop footage ownership exclusion).

<details>
<summary><b>Repository Structure</b></summary>

```text
quadblocks/
├── App/                           # Swift/AppKit shell, TouchMap, measurement hook, offline About dialog
├── Engine/                        # Rust/libkrun wrapper, patch, entitlements & build script
├── Game/                          # Board reader, geometric planner, round-robin coordinator, Turn & WindowPilot
├── Model/                         # Local sandboxed OmniJev worker, source/weight fetchers & SHA-256 manifest
├── Runtime/                       # VM lifecycle & adapted Inquiline 0.16.0 bridge files
├── Notices/                       # Verbatim upstream Apache-2.0 texts (Inquiline, libkrun)
├── Tests/                         # Unit tests, synthetic board probes, Footprint & live.py four-VM runner
├── scripts/                       # verify.py, env.sh, environment.example.sh, disks.py
├── docs/                          # VALIDATION.md, hero GIF & social preview card
├── *.command                      # doctor, prepare, test, build entry points (zsh)
├── README.md / README.zh-CN.md    # Bilingual documentation
├── LICENSE / NOTICE               # Verbatim Apache-2.0 + attribution
├── BRAND_POLICY.md                # Brand mark & third-party trademark boundaries
├── THIRD_PARTY_NOTICES.md         # Full dependency & SIL OFL 1.1 font audit
├── ASSET_PROVENANCE.md            # Media specs, trim window & ownership record
└── CONTRIBUTING.md / SECURITY.md  # Contribution guide & private vulnerability reporting
```

</details>

---

<table width="100%">
  <tr>
    <td align="left" valign="middle">
      <a href="https://github.com/Tao-of-Sailing">
        <picture>
          <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/logo/logo-icon-inverse.svg" />
          <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/logo/logo-icon.svg" />
          <img alt="航道 Tao.S" src="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/logo/logo-icon.svg" width="26" align="absmiddle" />
        </picture>
      </a>
      &nbsp;<strong>航道 Tao.S</strong> · 顺风轻舵，自然而为。 · <em>Light on the helm, moving with the wind.</em>
    </td>
    <td align="right" valign="middle" width="210">
      <a href="https://github.com/Tao-of-Sailing">
        <picture>
          <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/signature/signature-inverse.svg" />
          <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/signature/signature-primary.svg" />
          <img alt="Tao.S 航道签名" src="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/signature/signature-primary.svg" width="184" />
        </picture>
      </a>
    </td>
  </tr>
</table>
