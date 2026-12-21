<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-light.png" />
    <img alt="quadblocks · 航道 Tao.S" src="https://raw.githubusercontent.com/Tao-of-Sailing/Tao-of-Sailing/main/assets/banners/banner-quadblocks-light.png" width="100%" />
  </picture>
</p>

# quadblocks

**本来只想在 Mac 上顺手多开几个手游号，折腾一圈发现不好用、用着也卡，索性自己搭了一个。**

能力有限，目前先做成了 **QuadBlocks**：在一台 Apple Silicon Mac 上同时跑起四个独立 Android 15，用一个本机小模型（OmniJev）配合几何规划分窗玩四局俄罗斯方块，请大家鉴赏。日常推理在本机完成，零云端 API Token。

[实测记录](docs/VALIDATION.md) · [第三方许可](THIRD_PARTY_NOTICES.md) · [素材来源](ASSET_PROVENANCE.md) · [品牌政策](BRAND_POLICY.md) · [发行页](https://github.com/Tao-of-Sailing/quadblocks/releases)

[![航道 Tao.S](https://img.shields.io/badge/%E8%88%AA%E9%81%93-Tao.S-C88A3B?style=flat-square&labelColor=1D2F38)](https://github.com/Tao-of-Sailing)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-586B72?style=flat-square&labelColor=1D2F38)](LICENSE)
[![macOS arm64](https://img.shields.io/badge/macOS-14%2B_arm64_target-5C95A8?style=flat-square&labelColor=1D2F38)](#快速上手macos)
[![Stack](https://img.shields.io/badge/Swift_%2B_Rust_%2B_Python-source--only-5C95A8?style=flat-square&labelColor=1D2F38)](#你需要准备什么--仓库包含什么)
[![Android](https://img.shields.io/badge/VMs-4%C3%97_Android_15-5C95A8?style=flat-square&labelColor=1D2F38)](#工作原理)

[English](README.md) | **简体中文**

---

![QuadBlocks 首页总览海报：左侧展示四窗独立安卓实机画面，右侧呈现混合控制分工与瘦壳架构](docs/assets/hero-quadblocks.zh-CN.jpg)

![QuadBlocks 早期版本四窗独立运行 Android 并分别操作 BlockDrop 的 5 秒实机演示](docs/media/four-android-windows.gif)

*5 秒原速（1×）实机片段，录自早期混合版（窗口标题为「四窗方块」，简体中文界面），截取原片 `01:09.000–01:14.000` 并归一化为 `00:00–00:05`（`800×894`、60 帧、无音轨；独立于 2026-12-20 验收局）。这 5 秒内四窗核实块数各自独立推进：`01` 为 102→104、`02` 为 104→106（`Lines 3→4`）、`03` 为 92→93（`Lines 5→6`）、`04` 为 98→100（`Lines 5→6`）。**BlockDrop** 游戏画面版权归原权利人所有，不在本仓库 Apache-2.0 授权范围内。同源 `1600×1788` 高清 MP4 附于 [Release v1.0.0](https://github.com/Tao-of-Sailing/quadblocks/releases/tag/v1.0.0)。*

---

## 起因

最近想在 Mac 上同时多开几个手游号，试了一圈现成的安卓多开方案，感觉都不太顺手、用着也偏卡。干脆自己基于 **Inquiline** 与 **libkrun** 搭了四个隔离的 Android 15 虚拟机，每个窗口都有独立磁盘、原生画面和输入连接。

四窗跑起来之后，又顺手接了一个本机 **OmniJev** 进程（配合几何规划与快算回退）来分窗玩四局开源方块游戏 **BlockDrop**，既图个好玩，也拿它当作多窗独立控制与随时人工接管的直观验证。项目目前还是个窄范围早期原型，欢迎大家鉴赏、提意见或一起折腾。

## 核心亮点

1. **Rust / `libkrun` 四开独立 Android**：每个窗口拥有独立虚拟磁盘、原生 `576×1024` 帧流、输入连接与盘锁。
2. **一个本机 OmniJev 模型，四路分窗决策**：单进程通过本机管道轮询待选窗口，结合几何规划择优或核准落点，日常推理零云端 Token。
3. **落地回读与随时接管**：每次发键前校验会话与接管代次并拦截过期回复，下一块出现且堆面相符才计入落地；支持单窗交还手动（其余三窗继续），以及 `Esc` / `⌘.` 全局停止助手（虚拟机保持运行）。

## 工作原理

```text
4 个独立 Android 虚拟机（各自独立磁盘、576×1024 原生帧与输入连接）
        │
        ▼
  Game/Reader.swift  ──►  Game/Plan.swift（按空洞、起伏、堆高与消行保留最多 2 个候选）
        │
        ▼
  Game/Coordinator.swift（轮询队列） ──► 1 个本地 OmniJev 进程（sandbox-exec: deny network*）
        │                                  ▲ 排队超 5.5 s、活动块顶行 ≥ 9 或弃选时
        ▼                                  │ 回退至几何快算
  Game/Turn.swift & WindowPilot.swift（核对代次与画面、发键执行、回读确认落地）
```

- **混合架构分工**：几何规划器负责生成和筛选候选落点，OmniJev 负责多候选择优或单候选核准（两者均计入 `Jev`）。排队超过 `5.5 s`、活动块顶行达到 `9` 或模型弃选时可直接采用几何快算；模型进程异常退出时助手停止。
- **适配范围**：针对 **BlockDrop 1.0.82**（`versionCode 792`）默认浅色界面定制。

## 你需要准备什么 / 仓库包含什么

本仓库采用**源码优先**方式发布，Git 与 Release 均不包含预编译 `.app`、APK、Android 镜像、虚拟磁盘或模型权重。

日常四开跑的是自建的 Rust / `libkrun` 引擎 `zjr`；本机仍需安装 **Inquiline 0.16.0**，用来就地复用它的 Android 15 系统镜像、Linux 内核与 MoltenVK / gfxstream / slirp 运行库（首次制盘也会调用它做一次离线初始化），避免本仓库重复打包分发第三方二进制。

| 需在本机准备 | 仓库内包含 |
| --- | --- |
| Apple Silicon Mac（部署目标 `macOS 14+`）、APFS、至少 `20 GiB` 可用空间（实测机为 `32 GiB`） | Swift/AppKit 桌面壳（`App/`）、读图规划与控制器（`Game/`）、运行时与 Inquiline 适配（`Runtime/`） |
| **Inquiline 0.16.0**（安装于 `/Applications` 或 `~/Applications`；自定义路径见 `scripts/environment.example.sh`） | Rust 虚拟化引擎封装与 `libkrun` 补丁（`Engine/`） |
| Xcode Command Line Tools、Python 3.13、Java、Android SDK Build Tools 35.0.0（`apksigner`）、Rust 工具链（`aarch64-unknown-linux-musl` 目标） | 本机模型子进程、源码清单与沙盒封装（`Model/`） |
| 首次运行 `./prepare.command` 联网拉取固定版本依赖（`libkrun`、Fedora `virtio_mmio.ko`、F-Droid BlockDrop APK、Python 依赖与 OmniJev / Qwen3.5-0.8B 权重） | 便携校验脚本、单元测试、临时盘四开验收脚本（`scripts/`、`Tests/`）与 `Apache-2.0` 许可文件 |

## 快速上手（macOS）

### 方式一：瘦壳预发布包（`v1.1.0-preview.1`，ad-hoc 签名）

前往 **[Release v1.1.0-preview.1](https://github.com/Tao-of-Sailing/quadblocks/releases/tag/v1.1.0-preview.1)** 下载 `quadblocks-1.1.0-preview.1-macos-arm64-adhoc.zip`（下载 `1.5 MB` / 解压 `4.2 MB`）及 `.sha256` 校验文件。瘦壳包仅包含主程序、Rust `zjr` 引擎、解耦 `init` 与首次启动脚本，不含 `virtio_mmio.ko`、Android 镜像、APK 或模型权重。

1. 校验摘要（`shasum -a 256 -c quadblocks-1.1.0-preview.1-macos-arm64-adhoc.zip.sha256`），解压后拖入 `/Applications`。
2. 预发布包采用本机 ad-hoc 签名（未经 Apple 公证），首次打开若出现 Gatekeeper 拦截，请点「取消」，前往 **系统设置 → 隐私与安全性** 点击 **「仍要打开」**（保持系统 Gatekeeper 开启）。
3. 首次启动会弹出准备窗口，检测 **Inquiline 0.16.0** 与 **Python 3.13** 后，一键下载校验 `virtio_mmio.ko`（在本地合成 `boot.cpio`）、**BlockDrop 792**、四张独立 Android 15 盘与 **OmniJev / Qwen3.5-0.8B**（约 2.7 GB）至 `~/Library/Application Support/QuadBlocksStandalone/`。*（空白第二台 Mac 上的完整首次弹窗端到端流程尚未实测。）*

### 方式二：从源码构建

#### 1. 便携源码自检（任意装有 Python 3 的系统）

检查文件清单、UTF-8 无 BOM、隐私模式、相对链接、Python 语法、SHA-256 锁定值与上游许可摘要；在装有 Swift 的 macOS 上自动追加控制器单元测试，无需下载模型或启动虚拟机。

**Bash / Zsh**

```bash
python3 scripts/verify.py
```

**PowerShell**

```powershell
python scripts/verify.py
```

*非 macOS 环境仅执行静态检查，Windows 或 Linux 无法编译运行本应用。*

#### 2. 环境检查、准备、测试、构建与启动

**Bash / Zsh（macOS）**

```bash
./doctor.command
./prepare.command
./test.command
./build.command
open dist/QuadBlocks.app
```

**macOS 上的 PowerShell**

```powershell
zsh ./doctor.command
zsh ./prepare.command
zsh ./test.command
zsh ./build.command
open ./dist/QuadBlocks.app
```

- 自定义 Inquiline 或 Android SDK 路径时，可参照 `scripts/environment.example.sh` 在当前终端导出环境变量，再运行 `./dist/QuadBlocks.app/Contents/MacOS/QuadBlocksDesktop` 继承变量。
- 使用 `rustup` 时需先执行 `rustup target add aarch64-unknown-linux-musl`；实测工具链为 Rust `1.100.1`（edition 2024，`File.try_lock`）。
- `./prepare.command` 首次执行需要联网并校验摘要；完成后可离线编译与运行日常推理。
- 构建产物使用本机临时签名（`codesign --sign -`），未经 Apple 公证。

#### 3. 独立临时盘四开验收

```bash
python3.13 Tests/live.py
```

脚本会把准备阶段生成的空白模板克隆为 `/tmp` 下的四张 APFS 临时盘，以 `--measure` 启动验收，每约 `5 s` 记录六进程物理足迹，退出时自动清理临时盘。

## 操作与存档

| 操作 | 效果 |
| --- | --- |
| 启动应用 | 四台 Android 依次开机，助手默认暂停；失败窗口可单独重试 |
| `Jev 四路接管` | 启用四路助手（首次加载模型期间游戏继续运行） |
| 单窗切换 / 点击棋盘 | 在助手与手动操作间切换单窗（`←`/`→` 移动、`X` 旋转、空格直落） |
| `自动再来` | 默认开启，结算页自动开始新局 |
| `Esc` 或 `⌘.` | 停止派发新动作，虚拟机与游戏重力继续运行 |
| `⌘Q` | 保存状态并等待虚拟机正常关机后退出 |
| 菜单栏 → `关于 QuadBlocks` / `许可与说明` | 离线查看版本、开源许可与第三方致谢摘要 |

持久化存档位于 `~/Library/Application Support/QuadBlocksStandalone/792/{1..4}`，模型环境位于 `OmniJev`。同一磁盘请勿被两个实例同时打开。

## 实测概况

- **实测环境与结果**：Apple M5 / `32 GiB` / macOS `26.6` 临时盘四开验收通过，核实落地 `52` 块（Jev `25` + 快算 `27`）、消 `14` 行，后续响应中位数 `196 ms`，六进程物理足迹采样峰值 `16.06 GB`。
- **当前局限**：面向 BlockDrop 的混合控制原型（单模型轮询 + 几何规划与快算），不作通用手机代理；本轮呈现回调计数为 `0`，暂未测出真实显示帧率。
- **尚未实测**：空白第二台 Mac 从零安装、`macOS 14` 最低系统、低于 `32 GiB` 内存、长时间稳定性、正式签名公证等。

完整逐窗数据、历史基线与复现命令见 [docs/VALIDATION.md](docs/VALIDATION.md)。

## 致谢

这个小玩具能搭起来，离不开上游开源项目的积累：特别感谢 **[Inquiline](https://github.com/inquiline-app/inquiline)**（Apache-2.0）提供的 macOS Android 15 底层镜像、桥接协议与运行库参考，也感谢 **[libkrun](https://github.com/libkrun/libkrun)**、**[OmniJev](https://github.com/tinnel123666888/OmniJev)**（[官网](https://omnijev.net/) · [OmniJev-0.8B 适配器](https://huggingface.co/tinnel123/OmniJev-0.8B)，北京中关村学院、中国科学院自动化研究所、智进化）/ **[Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B)** 与开源方块游戏 **[BlockDrop](https://github.com/brandonp2412/BlockDrop)**。完整依赖与许可明细见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 许可、品牌与第三方致谢

- **原创源码、脚本与文档（[LICENSE](LICENSE) · [NOTICE](NOTICE)）**：采用 **Apache License 2.0**（`Copyright 2026 Tao-of-Sailing (航道 Tao.S)`）；随源码交付的改编部分 `Runtime/Bridge/`（Inquiline 0.16.0）与 `Engine/Android/libkrun.patch`（libkrun 2.0.0）沿用各自上游 **Apache-2.0**。
- **品牌政策（[BRAND_POLICY.md](BRAND_POLICY.md)）**：依据 Apache-2.0 第 6 条，`航道 Tao.S` / `Tao.S` 名称、`L1` 标志、`Z1` 篆印、仓库横幅与社交预览框架保留版权；对外分发的修改分叉请另起名称并移除官方品牌标识。
- **第三方依赖与素材边界**：依赖许可明细（含 `tqdm` `MPL-2.0 AND MIT`、`magma-gpu` 正文缺口、`winapi-*-gnu` 跨平台锁项、`OmniJev` 附注差异与 5 套 `SIL OFL 1.1` 字体致谢）见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)；演示素材与 BlockDrop 画面权属边界见 [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md)。

<details>
<summary><b>仓库结构</b></summary>

```text
quadblocks/
├── App/                           # Swift/AppKit 桌面壳、坐标映射、实测钩子与离线关于弹窗
├── Engine/                        # Rust/libkrun 引擎封装、补丁、权限配置与构建脚本
├── Game/                          # 读图、几何规划、轮询调度、Turn 与 WindowPilot
├── Model/                         # 本机禁网 OmniJev 子进程、源码/权重拉取与 SHA-256 清单
├── Runtime/                       # 虚拟机生命周期与 Inquiline 0.16.0 适配桥接文件
├── Notices/                       # 上游 Apache-2.0 原文（Inquiline、libkrun）
├── Tests/                         # 单元测试、合成棋盘探针、Footprint 与 live.py 验收脚本
├── scripts/                       # verify.py、env.sh、environment.example.sh、disks.py
├── docs/                          # VALIDATION.md、首屏动图与 OG 社交预览图
├── *.command                      # doctor、prepare、test、build 入口脚本（zsh）
├── README.md / README.zh-CN.md    # 中英双语首页
├── LICENSE / NOTICE               # 官方逐字节 Apache-2.0 与归属声明
├── BRAND_POLICY.md                # 品牌标识与第三方商标边界
├── THIRD_PARTY_NOTICES.md         # 全量依赖与 SIL OFL 1.1 字体审计
├── ASSET_PROVENANCE.md            # 素材规格、剪辑窗口与权属记录
└── CONTRIBUTING.md / SECURITY.md  # 贡献指引与私密漏洞上报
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
