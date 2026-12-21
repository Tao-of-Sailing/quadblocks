# 第三方来源与许可核对

核对日期：2026-12-20（2026-12-21 补充横幅与篆印开源字体致谢）。本仓原创源码、脚本与文档采用 **Apache License 2.0**（见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)，`Copyright 2026 Tao-of-Sailing (航道 Tao.S)`）；`Tao.S` 品牌标识与横幅保留版权（见 [BRAND_POLICY.md](BRAND_POLICY.md)）。以下上游组件、构建依赖与渲染字体各自适用其原许可，版权由原权利人保留。

## 随源码交付的改编部分

| 组件与来源 | 范围及原署名 | 实际比对 |
|---|---|---|
| [Inquiline 0.16.0](https://github.com/inquiline-app/inquiline) | Inquiline contributors。Runtime/Bridge 下四个 Swift 文件含来源和修改说明。调整逐实例连接、Metal 画面、触控与采样 | Apache-2.0，[原文](Notices/Inquiline.txt)与已安装包 Contents/Resources/LICENSE.txt 字节一致 |
| [libkrun 2.0.0](https://github.com/libkrun/libkrun/tree/35010041be248e17d662730b1869d249151918e2) | The libkrun Authors。交付[补丁](Engine/Android/libkrun.patch)。构建时单独取得上游源码，含 GPU、设备和 macOS 适配 | Apache-2.0，[原文](Notices/libkrun.txt)与固定源码根 LICENSE 字节一致 |

## 由使用者另行取得

校验摘要列取实际读取文件 SHA-256 的前 12 位。Inquiline 相对位置以应用内 Contents/Resources 为起点，版本取自该目录的 licenses/THIRD-PARTY-NOTICES.md 与项目锁定值。应用镜像内的整个操作系统与其依赖不随源码交付。

| 组件 / 版本 | 上游与声明 | 核对的原文或声明 | 摘要 |
|---|---|---|---|
| Inquiline 0.16.0 | Inquiline contributors · Apache-2.0 | `LICENSE.txt` | cfc7749b96f6 |
| QEMU 11.1.2 | QEMU contributors · GPL / LGPL，制盘工具 | `licenses/qemu-COPYING.txt` | dd3ce02338c3 |
| scrcpy server 5.0.1 | Genymobile · Apache-2.0 | `scrcpy-LICENSE.txt` | 01c12035bf35 |
| gfxstream e9eed53 | gfxstream contributors · Apache-2.0 | `licenses/gfxstream-LICENSE.txt` | 58d1e17ffe51 |
| rutabaga_gfx 60603af | ChromiumOS Authors · BSD-3-Clause | `licenses/rutabaga_gfx-LICENSE.txt` | 0fc4bdcfde77 |
| MoltenVK 1.4.2 | MoltenVK contributors · Apache-2.0 | `licenses/MoltenVK-LICENSE.txt` | cfc7749b96f6 |
| Vulkan loader 1.4.363.0 | Khronos / Vulkan contributors · Apache-2.0 | `licenses/vulkan-loader-LICENSE.txt` | 43c0a37e6a0f |
| libslirp 4.9.7 | Slirp contributors · BSD-3-Clause。构建使用同版本头文件 | `licenses/libslirp-COPYRIGHT.txt` | 5e81ad3841c9 |
| GLib 2.90.1 | GLib contributors · LGPL-2.1-or-later | `licenses/glib-COPYING.txt` | fa6f36630bb1 |
| Mesa 26.2.5 | Mesa contributors · 多许可，含 MIT | `licenses/Mesa-license.rst` | 0d1a0472ecc8 |
| Fedora Linux 7.2.7-200.fc44 | Linux kernel contributors · GPL-2.0-only。使用 vmlinux 和 virtio_mmio.ko | `licenses/GPL-2.0.txt` | edaef632cbb6 |
| Redroid 15.0.0_64only / Android 15 | Redroid / AOSP。已核镜像说明，未逐一审计系统包 | `licenses/THIRD-PARTY-NOTICES.md` | f1d075c2f246 |
| BlockDrop 1.0.82 / 792 | BlockDrop upstream · MIT。核对的是源树快照，APK 内素材另计 | [原文](https://github.com/brandonp2412/BlockDrop/blob/f8d5eb6069494f59f723d8ee4885a2ec5ce4fdae/LICENSE) | 184812c09a5c |
| Linux 7.2 | Linux kernel contributors · 上游 COPYING | [原文](https://github.com/torvalds/linux/blob/v7.2/COPYING) | fb5a425bd3b3 |
| Linux GPL-2.0 | Linux kernel contributors · GPL-2.0 | [原文](https://github.com/torvalds/linux/blob/v7.2/LICENSES/preferred/GPL-2.0) | 8780e78a1a73 |
| OmniJev v1.1 / MPS 适配 | Beijing Zhongguancun Academy, Institute of Automation of the Chinese Academy of Sciences, and Zevo（北京中关村学院、中国科学院自动化研究所、智进化）· Apache-2.0，保留上游附注（[官网](https://omnijev.net/)） | [原文](https://github.com/tinnel123666888/OmniJev/blob/5da4b5c4cd5cc2acb96d18beecbdf5972231ef1b/LICENSE) | c35d34d2a8cc |
| Qwen3.5-0.8B | Qwen · Apache-2.0，保留上游附注 | [原文](https://huggingface.co/Qwen/Qwen3.5-0.8B/blob/2fc06364715b967f1860aea9cf38778875588b17/LICENSE) | bbedc3fda330 |
| [OmniJev-0.8B adapter](https://huggingface.co/tinnel123/OmniJev-0.8B) | Beijing Zhongguancun Academy, Institute of Automation of the Chinese Academy of Sciences, and Zevo（北京中关村学院、中国科学院自动化研究所、智进化）· Apache-2.0，保留上游附注 | [原文](https://huggingface.co/tinnel123/OmniJev-0.8B/blob/3c9aa908f3c9d3f3ccf16bb281ee705d9e98252f/LICENSE) | c35d34d2a8cc |

[模型加载脚本](Model/source.py)只在准备阶段为 MPS 生成本机副本。OmniJev 上游 `LICENSE` 头仍提及旧底座 `Qwen3-VL-4B-Instruct`，当前 `v1.1` 文档与 [weights.py](Model/weights.py) 实际下载的是 `Qwen/Qwen3.5-0.8B` 与 `tinnel123/OmniJev-0.8B` 适配器（各自均为 Apache-2.0，两份许可分别核对）。未随源码分发模型、Android 镜像、APK、预编译库或 Linux 模块。发布二进制前须另审模块、对应源码、上游声明及游戏素材。界面使用系统字体，未分发字体文件。

## Python 环境

逐项读取 [固定版本](Model/requirements.txt) 的安装包许可。相对路径起点为 Python 3.13 的 site-packages。除单列的上游链接，表格给出实际核对的主许可文件。包含额外库的 wheel 仍以其完整 notices 为准。

| 包与上游版权归属 | 版本 | 许可声明 | 许可路径 | 摘要 |
|---|---|---|---|---|
| [accelerate](https://pypi.org/project/accelerate/1.16.0/) contributors | 1.16.0 | Apache | `accelerate-1.16.0.dist-info/licenses/LICENSE` | c71d239df917 |
| [annotated-doc](https://pypi.org/project/annotated-doc/0.0.7/) contributors | 0.0.7 | MIT | `annotated_doc-0.0.7.dist-info/licenses/LICENSE` | fff170779a6a |
| [annotated-types](https://pypi.org/project/annotated-types/0.8.0/) contributors | 0.8.0 | MIT | `annotated_types-0.8.0.dist-info/licenses/LICENSE` | fe1049884b1a |
| [anyio](https://pypi.org/project/anyio/4.16.0/) contributors | 4.16.0 | MIT | `anyio-4.16.0.dist-info/licenses/LICENSE` | 5361ac9dc58f |
| [click](https://pypi.org/project/click/8.5.1/) contributors | 8.5.1 | BSD-3-Clause | `click-8.5.1.dist-info/licenses/LICENSE.txt` | 9a8ad106a394 |
| [filelock](https://pypi.org/project/filelock/4.7.0/) contributors | 4.7.0 | MIT | `filelock-4.7.0.dist-info/licenses/LICENSE` | 608c89d5060a |
| [fsspec](https://pypi.org/project/fsspec/2026.9.0/) contributors | 2026.9.0 | BSD-3-Clause | `fsspec-2026.9.0.dist-info/licenses/LICENSE` | 2dc35496ce53 |
| [h11](https://pypi.org/project/h11/0.16.0/) contributors | 0.16.0 | MIT | `h11-0.16.0.dist-info/licenses/LICENSE.txt` | 37db5bb85926 |
| [hf-xet](https://pypi.org/project/hf-xet/1.8.2/) contributors | 1.8.2 | Apache-2.0 | `hf_xet-1.8.2.dist-info/licenses/LICENSE` | c71d239df917 |
| [httpcore2](https://pypi.org/project/httpcore2/2.18.1/) contributors | 2.18.1 | BSD-3-Clause | `httpcore2-2.18.1.dist-info/licenses/LICENSE.md` | c4df125c807b |
| [httpx2](https://pypi.org/project/httpx2/2.18.1/) contributors | 2.18.1 | BSD-3-Clause | `httpx2-2.18.1.dist-info/licenses/LICENSE.md` | 7e7d6dbaf7fe |
| [huggingface-hub](https://pypi.org/project/huggingface-hub/2.8.0/) contributors | 2.8.0 | Apache-2.0 | `huggingface_hub-2.8.0.dist-info/licenses/LICENSE` | c71d239df917 |
| [idna](https://pypi.org/project/idna/3.22/) contributors | 3.22 | BSD-3-Clause | `idna-3.22.dist-info/licenses/LICENSE.md` | 1a9a4f0e3d47 |
| [jinja2](https://pypi.org/project/jinja2/3.1.6/) contributors | 3.1.6 | BSD-3-Clause | `jinja2-3.1.6.dist-info/licenses/LICENSE.txt` | 3b49dcee4105 |
| [kernels](https://pypi.org/project/kernels/0.19.3/) contributors | 0.19.3 | Apache-2.0 | [LICENSE](https://github.com/huggingface/kernels/blob/v0.19.3/LICENSE) | c71d239df917 |
| [markdown-it-py](https://pypi.org/project/markdown-it-py/4.4.0/) contributors | 4.4.0 | MIT | `markdown_it_py-4.4.0.dist-info/licenses/LICENSE` | 4a2260d6e2cd |
| [markupsafe](https://pypi.org/project/markupsafe/3.0.4/) contributors | 3.0.4 | BSD-3-Clause | `markupsafe-3.0.4.dist-info/licenses/LICENSE.txt` | 489a8e110850 |
| [mdurl](https://pypi.org/project/mdurl/0.1.2/) contributors | 0.1.2 | MIT | `mdurl-0.1.2.dist-info/LICENSE` | 7c605df6e286 |
| [mpmath](https://pypi.org/project/mpmath/1.3.0/) contributors | 1.3.0 | BSD | `mpmath-1.3.0.dist-info/LICENSE` | c26cae81da45 |
| [networkx](https://pypi.org/project/networkx/3.7/) contributors | 3.7 | BSD-3-Clause | `networkx-3.7.dist-info/licenses/LICENSE.txt` | 6025f323ea29 |
| [numpy](https://pypi.org/project/numpy/2.5.5/) contributors | 2.5.5 | BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0 | `numpy-2.5.5.dist-info/licenses/LICENSE.txt` | 853f260937a6 |
| [packaging](https://pypi.org/project/packaging/26.4/) contributors | 26.4 | Apache-2.0 OR BSD-2-Clause | `packaging-26.4.dist-info/licenses/LICENSE` | cad1ef5bd340 |
| [peft](https://pypi.org/project/peft/0.22.0/) contributors | 0.22.0 | Apache | `peft-0.22.0.dist-info/LICENSE` | c71d239df917 |
| [pillow](https://pypi.org/project/pillow/13.0.0/) contributors | 13.0.0 | MIT-CMU | `pillow-13.0.0.dist-info/licenses/LICENSE` | dda12a98c197 |
| [psutil](https://pypi.org/project/psutil/7.2.2/) contributors | 7.2.2 | BSD-3-Clause | `psutil-7.2.2.dist-info/LICENSE` | b89c063b3786 |
| [pydantic](https://pypi.org/project/pydantic/2.14.4/) contributors | 2.14.4 | MIT | `pydantic-2.14.4.dist-info/licenses/LICENSE` | a9e186f3ca16 |
| [pydantic-core](https://pypi.org/project/pydantic-core/2.50.5/) contributors | 2.50.5 | MIT | `pydantic_core-2.50.5.dist-info/licenses/LICENSE` | 2afdd30d54b4 |
| [pygments](https://pypi.org/project/pygments/2.21.0/) contributors | 2.21.0 | BSD-2-Clause | `pygments-2.21.0.dist-info/licenses/LICENSE` | a9d66f1d526d |
| [pyyaml](https://pypi.org/project/pyyaml/6.0.5/) contributors | 6.0.5 | MIT | `pyyaml-6.0.5.dist-info/licenses/LICENSE` | 8d3928f9dc44 |
| [regex](https://pypi.org/project/regex/2026.12.19/) contributors | 2026.12.19 | Apache-2.0 AND CNRI-Python | `regex-2026.12.19.dist-info/licenses/LICENSE.txt` | bff55ef4cdcc |
| [rich](https://pypi.org/project/rich/15.0.0/) contributors | 15.0.0 | MIT | `rich-15.0.0.dist-info/licenses/LICENSE` | deed7c17a431 |
| [safetensors](https://pypi.org/project/safetensors/0.8.0/) contributors | 0.8.0 | Apache-2.0 | `safetensors-0.8.0.dist-info/licenses/LICENSE` | c71d239df917 |
| [setuptools](https://pypi.org/project/setuptools/84.2.1/) contributors | 84.2.1 | MIT | `setuptools-84.2.1.dist-info/licenses/LICENSE` | 86da0f01aeae |
| [shellingham](https://pypi.org/project/shellingham/1.5.4/) contributors | 1.5.4 | ISC License | `shellingham-1.5.4.dist-info/LICENSE` | f388fd38cad1 |
| [sympy](https://pypi.org/project/sympy/1.14.0/) contributors | 1.14.0 | BSD | `sympy-1.14.0.dist-info/licenses/LICENSE` | 07a5e9819f72 |
| [tokenizers](https://pypi.org/project/tokenizers/0.23.3/) contributors | 0.23.3 | Apache-2.0 | [LICENSE](https://github.com/huggingface/tokenizers/blob/v0.23.3/LICENSE) | c71d239df917 |
| [tomlkit](https://pypi.org/project/tomlkit/0.15.3/) contributors | 0.15.3 | MIT | `tomlkit-0.15.3.dist-info/licenses/LICENSE` | f2f9b460ba71 |
| [torch](https://pypi.org/project/torch/2.16.0/) contributors | 2.16.0 | Apache-2.0 AND Apache-2.0 WITH LLVM-exception AND BSD-2-Clause AND BSD-3-Clause AND BSL-1.0 AND ISC AND MIT AND Zlib | `torch-2.16.0.dist-info/licenses/LICENSE` | bd018feef882 |
| [torchvision](https://pypi.org/project/torchvision/0.29.2/) contributors | 0.29.2 | BSD | `torchvision-0.29.2.dist-info/LICENSE` | 6502f676851c |
| [tqdm](https://pypi.org/project/tqdm/4.70.2/) contributors | 4.70.2 | MPL-2.0 AND MIT | `tqdm-4.70.2.dist-info/licenses/LICENCE` | fcff87c3a47c |
| [transformers](https://pypi.org/project/transformers/5.27.1/) contributors | 5.27.1 | Apache 2.0 License | `transformers-5.27.1.dist-info/licenses/LICENSE` | 77fd4710def9 |
| [truststore](https://pypi.org/project/truststore/0.10.5/) contributors | 0.10.5 | MIT | `truststore-0.10.5.dist-info/licenses/LICENSE` | 33be7b7e8fa4 |
| [typer](https://pypi.org/project/typer/0.29.5/) contributors | 0.29.5 | MIT | `typer-0.29.5.dist-info/licenses/LICENSE` | 58992cebcf8d |
| [typing-extensions](https://pypi.org/project/typing-extensions/4.16.0/) contributors | 4.16.0 | PSF-2.0 | `typing_extensions-4.16.0.dist-info/licenses/LICENSE` | 3b2f81fe21d1 |
| [typing-inspection](https://pypi.org/project/typing-inspection/0.4.5/) contributors | 0.4.5 | MIT | `typing_inspection-0.4.5.dist-info/licenses/LICENSE` | 804b59b25f2c |

## Rust 锁文件

[Cargo.lock](Engine/Android/Cargo.lock) 包含多目标依赖。逐包核对下载归档 SHA-256 与锁文件。表内相对路径从对应 crate 的解包根目录起算，版权行见各自文件。没有附带正文时对照上游固定版本或列明缺口。表内包括非 macOS 目标，不能据此推算实际链接了全部包。

| 上游项目与原版权归属 | 版本 | 声明 | 核对位置 | 摘要 |
|---|---|---|---|---|
| krun-arch · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-arch-gen · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-cpuid · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-devices · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-display · The libkrun Authors | 0.2.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-hvf · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-kernel · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-polly · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-smbios · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-utils · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| krun-whp · The libkrun Authors | 0.1.0-2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| libkrun · The libkrun Authors | 2.0.0 | Apache-2.0 | [工作区 LICENSE](Notices/libkrun.txt) | cfc7749b96f6 |
| [acpi_tables](https://docs.rs/crate/acpi_tables/0.2.1/source/) · acpi_tables contributors | 0.2.1 | Apache-2.0 | `LICENSE-APACHE` | cfc7749b96f6 |
| [adler2](https://docs.rs/crate/adler2/2.0.1/source/) · adler2 contributors | 2.0.1 | 0BSD OR MIT OR Apache-2.0 | `LICENSE-0BSD` / `LICENSE-APACHE` / `LICENSE-MIT` | 861399f8c21c / 8ada45cd9f84 / 23f18e03dc49 |
| [allocator-api2](https://docs.rs/crate/allocator-api2/0.2.21/source/) · allocator-api2 contributors | 0.2.21 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 20fe7b00e904 / 36516aefdc84 |
| [anyhow](https://docs.rs/crate/anyhow/1.0.105/source/) · anyhow contributors | 1.0.105 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [autocfg](https://docs.rs/crate/autocfg/1.5.0/source/) · autocfg contributors | 1.5.0 | Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 27995d58ad5c |
| [bitflags](https://docs.rs/crate/bitflags/1.3.2/source/) · bitflags contributors | 1.3.2 | MIT/Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 6485b8ed310d |
| [bitflags](https://docs.rs/crate/bitflags/2.11.0/source/) · bitflags contributors | 2.11.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 6485b8ed310d |
| [bzip2](https://docs.rs/crate/bzip2/0.5.2/source/) · bzip2 contributors | 0.5.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c8c6324cf2f0 |
| [bzip2-sys](https://docs.rs/crate/bzip2-sys/0.1.13+1.0.8/source/) · bzip2-sys contributors | 0.1.13+1.0.8 | MIT/Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c8c6324cf2f0 |
| [caps](https://docs.rs/crate/caps/0.5.6/source/) · caps contributors | 0.5.6 | MIT/Apache-2.0 | `LICENSE-APACHE-2.0` / `LICENSE-MIT` | cfc7749b96f6 / cb5aedb296c5 |
| [cc](https://docs.rs/crate/cc/1.15.0/source/) · cc contributors | 1.15.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [cfg-if](https://docs.rs/crate/cfg-if/1.0.4/source/) · cfg-if contributors | 1.0.4 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [cfg_aliases](https://docs.rs/crate/cfg_aliases/0.2.1/source/) · cfg_aliases contributors | 0.2.1 | MIT | `LICENSE` | 31b94860253d |
| [chacha20](https://docs.rs/crate/chacha20/0.10.2/source/) · chacha20 contributors | 0.10.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a9040321c371 / b8c6939380a4 |
| [cpufeatures](https://docs.rs/crate/cpufeatures/0.3.2/source/) · cpufeatures contributors | 0.3.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a9040321c371 / 73b9dc2e79c7 |
| [crc32fast](https://docs.rs/crate/crc32fast/1.5.0/source/) · crc32fast contributors | 1.5.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | c6596eb7be85 / 61d383b05b87 |
| [crossbeam-channel](https://docs.rs/crate/crossbeam-channel/0.5.15/source/) · crossbeam-channel contributors | 0.5.15 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` / `LICENSE-THIRD-PARTY` | a60eea817514 / 5734ed989dfc / b16db96b93b1 |
| [crossbeam-utils](https://docs.rs/crate/crossbeam-utils/0.8.21/source/) · crossbeam-utils contributors | 0.8.21 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 5734ed989dfc |
| [equivalent](https://docs.rs/crate/equivalent/1.0.2/source/) · equivalent contributors | 1.0.2 | Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 7365cc8878a1 |
| [errno](https://docs.rs/crate/errno/0.3.14/source/) · errno contributors | 0.3.14 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 8764a5976757 |
| [ffier](https://docs.rs/crate/ffier/0.4.1/source/) · ffier contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [ffier-bridge](https://docs.rs/crate/ffier-bridge/0.4.1/source/) · ffier-bridge contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [ffier-builtins](https://docs.rs/crate/ffier-builtins/0.4.1/source/) · ffier-builtins contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [ffier-impl](https://docs.rs/crate/ffier-impl/0.4.1/source/) · ffier-impl contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [ffier-rt](https://docs.rs/crate/ffier-rt/0.4.1/source/) · ffier-rt contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [ffier-schema](https://docs.rs/crate/ffier-schema/0.4.1/source/) · ffier-schema contributors | 0.4.1 | Apache-2.0 | [LICENSE](https://github.com/mtjhrc/ffier/blob/ef1bfd4c796827a2092eaff51fb4aeafb72ddce3/LICENSE) | cfc7749b96f6 |
| [find-msvc-tools](https://docs.rs/crate/find-msvc-tools/0.1.18/source/) · find-msvc-tools contributors | 0.1.18 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [flate2](https://docs.rs/crate/flate2/1.1.9/source/) · flate2 contributors | 1.1.9 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 025436edff4c |
| [foldhash](https://docs.rs/crate/foldhash/0.1.5/source/) · foldhash contributors | 0.1.5 | Zlib | `LICENSE` | b1181a40b2a7 |
| [foldhash](https://docs.rs/crate/foldhash/0.2.0/source/) · foldhash contributors | 0.2.0 | Zlib | `LICENSE` | b1181a40b2a7 |
| [getrandom](https://docs.rs/crate/getrandom/0.4.2/source/) · getrandom contributors | 0.4.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | aaff376532ea / 523a42c25d24 |
| [hashbrown](https://docs.rs/crate/hashbrown/0.15.5/source/) · hashbrown contributors | 0.15.5 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / ff8f68cb076c |
| [hashbrown](https://docs.rs/crate/hashbrown/0.16.1/source/) · hashbrown contributors | 0.16.1 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / ff8f68cb076c |
| [hashbrown](https://docs.rs/crate/hashbrown/0.17.2/source/) · hashbrown contributors | 0.17.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / ff8f68cb076c |
| [heck](https://docs.rs/crate/heck/0.5.0/source/) · heck contributors | 0.5.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 7b63ecd5f190 |
| [id-arena](https://docs.rs/crate/id-arena/2.3.0/source/) · id-arena contributors | 2.3.0 | MIT/Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [imago](https://docs.rs/crate/imago/0.2.6/source/) · imago contributors | 0.2.6 | MIT | `LICENSE` | e8783eecfe47 |
| [indexmap](https://docs.rs/crate/indexmap/2.15.0/source/) · indexmap contributors | 2.15.0 | Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / ecc269ef87fd |
| [itoa](https://docs.rs/crate/itoa/1.0.18/source/) · itoa contributors | 1.0.18 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [jobserver](https://docs.rs/crate/jobserver/0.1.36/source/) · jobserver contributors | 0.1.36 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [kvm-bindings](https://docs.rs/crate/kvm-bindings/0.14.2/source/) · kvm-bindings contributors | 0.14.2 | Apache-2.0 | `LICENSE` | cfc7749b96f6 |
| [kvm-ioctls](https://docs.rs/crate/kvm-ioctls/0.25.1/source/) · kvm-ioctls contributors | 0.25.1 | Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-MIT` | cfc7749b96f6 / 6ae314acf8e0 |
| [leb128fmt](https://docs.rs/crate/leb128fmt/0.1.0/source/) · leb128fmt contributors | 0.1.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 23f18e03dc49 |
| [libc](https://docs.rs/crate/libc/0.2.186/source/) · libc contributors | 0.2.186 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 123a331b5dbf |
| [libloading](https://docs.rs/crate/libloading/0.8.9/source/) · libloading contributors | 0.8.9 | ISC | `LICENSE` | b29f8b014523 |
| [linux-loader](https://docs.rs/crate/linux-loader/0.14.0/source/) · linux-loader contributors | 0.14.0 | Apache-2.0 AND BSD-3-Clause | `LICENSE-APACHE` / `LICENSE-BSD-3-Clause` | 000b4962e6b2 / a6d3ebd1c2f3 |
| [linux-raw-sys](https://docs.rs/crate/linux-raw-sys/0.12.1/source/) · linux-raw-sys contributors | 0.12.1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [lock_api](https://docs.rs/crate/lock_api/0.4.14/source/) · lock_api contributors | 0.4.14 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c9a75f18b9ab |
| [log](https://docs.rs/crate/log/0.4.29/source/) · log contributors | 0.4.29 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 6485b8ed310d |
| [lru](https://docs.rs/crate/lru/0.16.3/source/) · lru contributors | 0.16.3 | MIT | `LICENSE` | 061dc50af2cd |
| [mach2](https://docs.rs/crate/mach2/0.7.0/source/) · mach2 contributors | 0.7.0 | BSD-2-Clause OR MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-BSD` / `LICENSE-MIT` | 62c7a1e35f56 / 044983df14c9 / 3f9f0f7e5a59 |
| [magma-gpu](https://docs.rs/crate/magma-gpu/0.1.90/source/) · Google · magma-gpu | 0.1.90 | MIT | [lib.rs 文件头](https://docs.rs/crate/magma-gpu/0.1.90/source/lib.rs)与 Cargo.toml。crate 未附 MIT 正文，需另核，不套用父仓库 BSD 文本 | df8bd720f264 |
| [maybe-async](https://docs.rs/crate/maybe-async/0.2.11/source/) · maybe-async contributors | 0.2.11 | MIT | `LICENSE` | 233be68ab89e |
| [memchr](https://docs.rs/crate/memchr/2.8.0/source/) · memchr contributors | 2.8.0 | Unlicense OR MIT | `COPYING` / `LICENSE-MIT` / `UNLICENSE` | 01c266bced4a / 0f96a83840e1 / 7e12e5df4bae |
| [memoffset](https://docs.rs/crate/memoffset/0.9.1/source/) · memoffset contributors | 0.9.1 | MIT | `LICENSE` | 3234ac558162 |
| [miniz_oxide](https://docs.rs/crate/miniz_oxide/0.8.9/source/) · miniz_oxide contributors | 0.8.9 | MIT OR Zlib OR Apache-2.0 | `LICENSE` / `LICENSE-APACHE.md` / `LICENSE-MIT.md` / `LICENSE-ZLIB.md` | 4108245a1f2d / 0d542e0c8804 / 799e9ca9d179 / 0a54e647fe54 |
| [nix](https://docs.rs/crate/nix/0.30.1/source/) · nix contributors | 0.30.1 | MIT | `LICENSE` | 66e3ee1fa7f9 |
| [once_cell](https://docs.rs/crate/once_cell/1.21.4/source/) · once_cell contributors | 1.21.4 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 23f18e03dc49 |
| [page_size](https://docs.rs/crate/page_size/0.6.0/source/) · page_size contributors | 0.6.0 | MIT/Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 769f80b5bcb4 / 14435fbcd271 |
| [parking_lot](https://docs.rs/crate/parking_lot/0.12.5/source/) · parking_lot contributors | 0.12.5 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c9a75f18b9ab |
| [parking_lot_core](https://docs.rs/crate/parking_lot_core/0.9.12/source/) · parking_lot_core contributors | 0.9.12 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c9a75f18b9ab |
| [pin-project-lite](https://docs.rs/crate/pin-project-lite/0.2.19/source/) · pin-project-lite contributors | 0.2.19 | Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-MIT` | 0d542e0c8804 / 23f18e03dc49 |
| [pkg-config](https://docs.rs/crate/pkg-config/0.3.32/source/) · pkg-config contributors | 0.3.32 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 378f5840b258 |
| [prettyplease](https://docs.rs/crate/prettyplease/0.2.37/source/) · prettyplease contributors | 0.2.37 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [proc-macro2](https://docs.rs/crate/proc-macro2/1.0.106/source/) · proc-macro2 contributors | 1.0.106 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [quote](https://docs.rs/crate/quote/1.0.45/source/) · quote contributors | 1.0.45 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [r-efi](https://docs.rs/crate/r-efi/6.0.0/source/) · r-efi contributors | 6.0.0 | MIT OR Apache-2.0 OR LGPL-2.1-or-later | [AUTHORS](https://github.com/r-efi/r-efi/blob/7e1b0322d31d625f81a5656096330934f9cd835d/AUTHORS) | d027e91dbc9c |
| [rand](https://docs.rs/crate/rand/0.10.2/source/) · rand contributors | 0.10.2 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 35242e7a83f6 / 209fbbe0ad52 |
| [rand_core](https://docs.rs/crate/rand_core/0.10.1/source/) · rand_core contributors | 0.10.1 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 6df43f6f4b5d / 8b6e9feec03e |
| [redox_syscall](https://docs.rs/crate/redox_syscall/0.5.18/source/) · redox_syscall contributors | 0.5.18 | MIT | `LICENSE` | efcfee7981ff |
| [remain](https://docs.rs/crate/remain/0.2.15/source/) · remain contributors | 0.2.15 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [rustc_version](https://docs.rs/crate/rustc_version/0.4.1/source/) · rustc_version contributors | 0.4.1 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / c9a75f18b9ab |
| [rustix](https://docs.rs/crate/rustix/1.1.4/source/) · rustix contributors | 1.1.4 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [rutabaga_gfx](https://docs.rs/crate/rutabaga_gfx/0.1.90/source/) · rutabaga_gfx contributors | 0.1.90 | BSD-3-Clause | `LICENSE` | 0fc4bdcfde77 |
| [scopeguard](https://docs.rs/crate/scopeguard/1.2.0/source/) · scopeguard contributors | 1.2.0 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / fb77f0a9c53e |
| [semver](https://docs.rs/crate/semver/1.0.27/source/) · semver contributors | 1.0.27 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [serde](https://docs.rs/crate/serde/1.0.228/source/) · serde contributors | 1.0.228 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [serde_core](https://docs.rs/crate/serde_core/1.0.228/source/) · serde_core contributors | 1.0.228 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [serde_derive](https://docs.rs/crate/serde_derive/1.0.228/source/) · serde_derive contributors | 1.0.228 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [serde_json](https://docs.rs/crate/serde_json/1.0.149/source/) · serde_json contributors | 1.0.149 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [shlex](https://docs.rs/crate/shlex/2.0.1/source/) · shlex contributors | 2.0.1 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 553fffcd9b1c / 4455bf75a911 |
| [simd-adler32](https://docs.rs/crate/simd-adler32/0.3.8/source/) · simd-adler32 contributors | 0.3.8 | MIT | `LICENSE.md` | 42a35170233e |
| [smallvec](https://docs.rs/crate/smallvec/1.16.4/source/) · smallvec contributors | 1.16.4 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 0b28172679e0 |
| [syn](https://docs.rs/crate/syn/2.0.117/source/) · syn contributors | 2.0.117 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [thiserror](https://docs.rs/crate/thiserror/1.0.69/source/) · thiserror contributors | 1.0.69 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [thiserror](https://docs.rs/crate/thiserror/2.0.18/source/) · thiserror contributors | 2.0.18 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [thiserror-impl](https://docs.rs/crate/thiserror-impl/1.0.69/source/) · thiserror-impl contributors | 1.0.69 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [thiserror-impl](https://docs.rs/crate/thiserror-impl/2.0.18/source/) · thiserror-impl contributors | 2.0.18 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | 62c7a1e35f56 / 23f18e03dc49 |
| [tracing](https://docs.rs/crate/tracing/0.1.44/source/) · tracing contributors | 0.1.44 | MIT | `LICENSE` | 898b1ae9821e |
| [tracing-attributes](https://docs.rs/crate/tracing-attributes/0.1.31/source/) · tracing-attributes contributors | 0.1.31 | MIT | `LICENSE` | 898b1ae9821e |
| [tracing-core](https://docs.rs/crate/tracing-core/0.1.36/source/) · tracing-core contributors | 0.1.36 | MIT | `LICENSE` | 898b1ae9821e |
| [unicode-ident](https://docs.rs/crate/unicode-ident/1.0.24/source/) · unicode-ident contributors | 1.0.24 | (MIT OR Apache-2.0) AND Unicode-3.0 | `LICENSE-APACHE` / `LICENSE-MIT` / `LICENSE-UNICODE` | 62c7a1e35f56 / 23f18e03dc49 / f7db81051789 |
| [unicode-xid](https://docs.rs/crate/unicode-xid/0.2.6/source/) · unicode-xid contributors | 0.2.6 | MIT OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | a60eea817514 / 7b63ecd5f190 |
| [virtio-bindings](https://docs.rs/crate/virtio-bindings/0.2.7/source/) · virtio-bindings contributors | 0.2.7 | BSD-3-Clause OR Apache-2.0 | `LICENSE-APACHE` / `LICENSE-BSD-3-Clause` | cfc7749b96f6 / a6d3ebd1c2f3 |
| [vm-fdt](https://docs.rs/crate/vm-fdt/0.3.0/source/) · vm-fdt contributors | 0.3.0 | Apache-2.0 OR BSD-3-Clause | `LICENSE-APACHE` / `LICENSE-BSD-3-Clause` | cfc7749b96f6 / a6d3ebd1c2f3 |
| [vm-memory](https://docs.rs/crate/vm-memory/0.18.0/source/) · vm-memory contributors | 0.18.0 | Apache-2.0 OR BSD-3-Clause | `LICENSE-APACHE` / `LICENSE-BSD-3-Clause` | cfc7749b96f6 / a6d3ebd1c2f3 |
| [vmm-sys-util](https://docs.rs/crate/vmm-sys-util/0.15.0/source/) · vmm-sys-util contributors | 0.15.0 | BSD-3-Clause | `LICENSE-BSD-3-Clause` | a6d3ebd1c2f3 |
| [wasip2](https://docs.rs/crate/wasip2/1.0.4+wasi-0.2.12/source/) · wasip2 contributors | 1.0.4+wasi-0.2.12 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wasip3](https://docs.rs/crate/wasip3/0.4.0+wasi-0.3.0-rc-2026-01-06/source/) · wasip3 contributors | 0.4.0+wasi-0.3.0-rc-2026-01-06 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-MIT](https://github.com/bytecodealliance/wasi-rs/blob/06ce201370fcde0d1b0d47cac8ecb1b0b312c9f9/LICENSE-MIT) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasi-rs/blob/06ce201370fcde0d1b0d47cac8ecb1b0b312c9f9/LICENSE-APACHE) | 23f18e03dc49 / a60eea817514 |
| [wasm-encoder](https://docs.rs/crate/wasm-encoder/0.244.0/source/) · wasm-encoder contributors | 0.244.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-Apache-2.0_WITH_LLVM-exception](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-Apache-2.0_WITH_LLVM-exception) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-APACHE) / [LICENSE-MIT](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-MIT) | 268872b9816f / a60eea817514 / 23f18e03dc49 |
| [wasm-metadata](https://docs.rs/crate/wasm-metadata/0.244.0/source/) · wasm-metadata contributors | 0.244.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-Apache-2.0_WITH_LLVM-exception](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-Apache-2.0_WITH_LLVM-exception) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-APACHE) / [LICENSE-MIT](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-MIT) | 268872b9816f / a60eea817514 / 23f18e03dc49 |
| [wasmparser](https://docs.rs/crate/wasmparser/0.244.0/source/) · wasmparser contributors | 0.244.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-Apache-2.0_WITH_LLVM-exception](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-Apache-2.0_WITH_LLVM-exception) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-APACHE) / [LICENSE-MIT](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-MIT) | 268872b9816f / a60eea817514 / 23f18e03dc49 |
| [winapi](https://docs.rs/crate/winapi/0.3.9/source/) · winapi contributors | 0.3.9 | MIT/Apache-2.0 | `LICENSE-APACHE` / `LICENSE-MIT` | b40930bbcf80 / ce7bc3499fee |
| [winapi-i686-pc-windows-gnu](https://docs.rs/crate/winapi-i686-pc-windows-gnu/0.4.0/source/) · winapi-i686-pc-windows-gnu contributors | 0.4.0 | MIT/Apache-2.0 | [LICENSE-MIT](https://github.com/retep998/winapi-rs/blob/0.3.9/LICENSE-MIT) / [LICENSE-APACHE](https://github.com/retep998/winapi-rs/blob/0.3.9/LICENSE-APACHE) | ce7bc3499fee / b40930bbcf80 |
| [winapi-x86_64-pc-windows-gnu](https://docs.rs/crate/winapi-x86_64-pc-windows-gnu/0.4.0/source/) · winapi-x86_64-pc-windows-gnu contributors | 0.4.0 | MIT/Apache-2.0 | [LICENSE-MIT](https://github.com/retep998/winapi-rs/blob/0.3.9/LICENSE-MIT) / [LICENSE-APACHE](https://github.com/retep998/winapi-rs/blob/0.3.9/LICENSE-APACHE) | ce7bc3499fee / b40930bbcf80 |
| [windows-link](https://docs.rs/crate/windows-link/0.2.1/source/) · windows-link contributors | 0.2.1 | MIT OR Apache-2.0 | `license-apache-2.0` / `license-mit` | c16f8dcf1a36 / c2cfccb812fe |
| [windows-sys](https://docs.rs/crate/windows-sys/0.61.2/source/) · windows-sys contributors | 0.61.2 | MIT OR Apache-2.0 | `license-apache-2.0` / `license-mit` | c16f8dcf1a36 / c2cfccb812fe |
| [wit-bindgen](https://docs.rs/crate/wit-bindgen/0.51.0/source/) · wit-bindgen contributors | 0.51.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wit-bindgen](https://docs.rs/crate/wit-bindgen/0.57.1/source/) · wit-bindgen contributors | 0.57.1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wit-bindgen-core](https://docs.rs/crate/wit-bindgen-core/0.51.0/source/) · wit-bindgen-core contributors | 0.51.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wit-bindgen-rust](https://docs.rs/crate/wit-bindgen-rust/0.51.0/source/) · wit-bindgen-rust contributors | 0.51.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wit-bindgen-rust-macro](https://docs.rs/crate/wit-bindgen-rust-macro/0.51.0/source/) · wit-bindgen-rust-macro contributors | 0.51.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-Apache-2.0_WITH_LLVM-exception` / `LICENSE-MIT` | a60eea817514 / 268872b9816f / 23f18e03dc49 |
| [wit-component](https://docs.rs/crate/wit-component/0.244.0/source/) · wit-component contributors | 0.244.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-Apache-2.0_WITH_LLVM-exception](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-Apache-2.0_WITH_LLVM-exception) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-APACHE) / [LICENSE-MIT](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-MIT) | 268872b9816f / a60eea817514 / 23f18e03dc49 |
| [wit-parser](https://docs.rs/crate/wit-parser/0.244.0/source/) · wit-parser contributors | 0.244.0 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT | [LICENSE-Apache-2.0_WITH_LLVM-exception](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-Apache-2.0_WITH_LLVM-exception) / [LICENSE-APACHE](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-APACHE) / [LICENSE-MIT](https://github.com/bytecodealliance/wasm-tools/blob/d4e317f22c3bace76cb3205003bcc34b4929037d/LICENSE-MIT) | 268872b9816f / a60eea817514 / 23f18e03dc49 |
| [zerocopy](https://docs.rs/crate/zerocopy/0.8.47/source/) · zerocopy contributors | 0.8.47 | BSD-2-Clause OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-BSD` / `LICENSE-MIT` | 9d185ac6703c / 83c1763356e8 / 1a2f5c12ddc9 |
| [zerocopy-derive](https://docs.rs/crate/zerocopy-derive/0.8.47/source/) · zerocopy-derive contributors | 0.8.47 | BSD-2-Clause OR Apache-2.0 OR MIT | `LICENSE-APACHE` / `LICENSE-BSD` / `LICENSE-MIT` | 9d185ac6703c / 83c1763356e8 / 1a2f5c12ddc9 |
| [zmij](https://docs.rs/crate/zmij/1.0.21/source/) · zmij contributors | 1.0.21 | MIT | `LICENSE-MIT` | 23f18e03dc49 |
| [zstd](https://docs.rs/crate/zstd/0.14.5/source/) · zstd contributors | 0.14.5 | BSD-3-Clause | `LICENSE` | ce4868c8e4eb |
| [zstd-safe](https://docs.rs/crate/zstd-safe/8.4.0/source/) · zstd-safe contributors | 8.4.0 | BSD-3-Clause | `LICENSE` | ce4868c8e4eb |
| [zstd-sys](https://docs.rs/crate/zstd-sys/2.2.0+zstd.1.6.0/source/) · zstd-sys contributors | 2.2.0+zstd.1.6.0 | BSD-3-Clause AND BSD-2-Clause | `LICENSE` / `LICENSE.BSD-2-Clause` / `LICENSE.BSD-3-Clause` | ce4868c8e4eb / 982cd76c8a6b / bf7017a73a95 |

winapi 架构辅助包核对的是同一仓库 0.3.9 的根许可，两个 0.4.0 辅助包归档未附独立正文。`magma-gpu 0.1.90` 的包元数据与代码头声明 MIT，父仓库根文件为 BSD 文本。本仓库仅交付源码与版本锁；若未来分发预编译包，需另核 Fedora 内核模块（GPL-2.0-only）、对应源码及 `tqdm`（MPL-2.0 AND MIT）等分发义务。

## 文档横幅、社交预览与品牌落款开源字体（SIL OFL 1.1）

README 顶部亮/暗横幅、社交预览图（`docs/assets/social-preview-quadblocks.png`）与页脚统一落款渲染或引用以下开源字体（均遵循 **SIL Open Font License 1.1**）：

- **Kaiyuan Small Seal Font（开元小篆）**：[frankslin/kaiyuan-small-seal-font](https://github.com/frankslin/kaiyuan-small-seal-font)（SIL OFL 1.1；公版底本为清同治十二年陈昌治刻本《说文解字》；静态矢量化字形 `U+3E897`「𣃚/航」与 `U+3D55D`「道」嵌入 `Z1` 篆印）
- **LXGW WenKai（霞鹜文楷）**：[lxgw/LxgwWenKai](https://github.com/lxgw/LxgwWenKai)（SIL OFL 1.1）
- **Source Sans 3**：[adobe-fonts/source-sans](https://github.com/adobe-fonts/source-sans)（SIL OFL 1.1）
- **Noto Sans SC**：[notofonts/noto-cjk](https://github.com/notofonts/noto-cjk)（SIL OFL 1.1）
- **Source Code Pro**：[adobe-fonts/source-code-pro](https://github.com/adobe-fonts/source-code-pro)（SIL OFL 1.1）
