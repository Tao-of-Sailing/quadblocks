# Brand Policy & Asset Boundaries / 品牌政策与素材边界

This document sits alongside the [Apache License, Version 2.0](LICENSE) governing the original source code of **QuadBlocks**. It leaves the Apache-2.0 code license unchanged and defines the boundaries for Tao-of-Sailing brand marks, third-party trademarks, and demo media.

本文档独立于源码适用的 [Apache License 2.0](LICENSE)，仅说明 **航道 Tao.S (`Tao-of-Sailing`)** 的品牌标识、第三方商标与演示画面的版权边界，不对源码授权附加限制。

---

## 1. Apache-2.0 Scope (Original Code & Docs)

Original files in this repository are licensed under **Apache-2.0** (see [LICENSE](LICENSE) and [NOTICE](NOTICE)):

- macOS app code (`App/`);
- Virtualization engine source and build configuration (`Engine/`, with `libkrun.patch` remaining Apache-2.0 under upstream terms);
- Game reading, geometric planning, coordination, and controller modules (`Game/`);
- Local model worker, pin manifests, and sandbox wrapper (`Model/`);
- Runtime orchestration and adapted bridge files (`Runtime/`, with `Runtime/Bridge/*.swift` remaining Apache-2.0 from Inquiline v0.16.0);
- Scripts, tests, and documentation (`scripts/`, `Tests/`, `*.command`, `README.md`, `README.zh-CN.md`, `docs/*.md`).

---

## 2. Brand Marks & Promotional Artwork (All Rights Reserved)

Consistent with Section 6 of Apache-2.0, the following brand assets remain **All Rights Reserved** by `Tao-of-Sailing (航道 Tao.S)`:

- The `航道 Tao.S` / `Tao.S` names, `L1` twin-sail mark, and `Z1` Shuowen Xiaozhuan seal;
- Repository header banners (`banner-quadblocks-light.png` / `banner-quadblocks-dark.png`) hosted in `Tao-of-Sailing/Tao-of-Sailing`;
- The branded framing elements of `docs/assets/social-preview-quadblocks.png` (excluding the embedded gameplay frame, which belongs to its upstream game rights holders).

Open-source typeface attributions for rendered banners, seals, and the social preview are recorded in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## 3. Third-Party Trademarks & Gameplay Footage

- **Non-affiliation:** QuadBlocks is an independent open-source project. It is unaffiliated with and unendorsed by Apple Inc., Google LLC, the Android Open Source Project, Redroid, Inquiline, libkrun, BlockDrop, OmniJev, or Qwen. Names such as macOS, Apple Silicon, Android, BlockDrop, Inquiline, libkrun, and OmniJev appear purely to describe technical compatibility.
- **Demo media exclusion:** `docs/media/four-android-windows.gif`, the optional Release video `quadblocks-1.0.0-demo-early-build.mp4`, and the embedded app capture inside `docs/assets/social-preview-quadblocks.png` show an early run controlling the third-party Android game **BlockDrop**. BlockDrop's in-game visuals, layout, and artwork belong to their respective rights holders and lie outside QuadBlocks' Apache-2.0 license.
- **Unbundled runtime components:** This repository ships source code only. Users fetch Inquiline 0.16.0, Android/Redroid system images, Fedora kernel modules (`virtio_mmio.ko`), BlockDrop APK, and OmniJev / Qwen3.5-0.8B weights separately under each upstream project's license.

---

## 4. Forks & Redistribution Guide

| Scenario | Official Brand Marks Allowed? | Notes |
| --- | --- | --- |
| Compiling official source for personal use | Yes | Keep `LICENSE`, `NOTICE`, and `Notices/` intact. |
| Private or internal forks | Yes | Provided they are not distributed externally as official Tao-of-Sailing builds. |
| Reviews, tutorials, screenshots, or demos | Yes | Nominative references and screenshots are welcome without implying endorsement. |
| Publicly distributed modified forks | Please rebrand | Choose a distinct app name and remove Tao-of-Sailing banners, seals, and signature references. |
