# 素材来源与权属记录 / Asset Provenance

本仓库以源码发布为主，仅包含下方明确登记的轻量展示素材；应用包、APK、Android 镜像、虚拟磁盘、模型权重与原始录屏均不在 Git 仓库内。

| 素材 | 规格与位置 | 来源与剪辑窗口 | 权属与处理 |
| --- | --- | --- | --- |
| 首屏 5 秒演示动图 | `docs/media/four-android-windows.gif`（`800×894`，60 帧，5.0 s，原速 1×，`429,510` 字节，SHA-256 前 12 位 `b8208eceb255`） | 维护者实机录屏，展示早期混合版（窗口标题为「四窗方块」，简体中文界面）。截取原片 `01:09.000–01:14.000`，归一化为 `00:00–00:05`，无音轨；独立于 2026-12-20 验收局 | 界面外壳与控制流程来自本项目早期版本；内嵌 **BlockDrop** 画面归原游戏权利人所有，不在 Apache-2.0 授权范围内。已逐帧抽查首、中、末画面，未含桌面通知、账号信息或个人路径 |
| Release 5 秒高清视频 | `quadblocks-1.0.0-demo-early-build.mp4`（`1600×1788`，150 帧，5.0 s，原速 1×，`287,910` 字节，H.264，无音轨；仅随 `v1.0.0` Release 分发，不入 Git） | 与上方 GIF 同源同窗口（原片 `01:09.000–01:14.000`） | 同上 |
| 中英双语首页 Hero 海报 | `docs/assets/hero-quadblocks.jpg`、`docs/assets/hero-quadblocks.zh-CN.jpg`（`2400×1500` JPEG） | 沿用「清风手札」品牌框架（`L1`、`Tao.S + Z1` 与 `B1` 水彩），内嵌上述早期视频尾帧与控制管线示意图 | 品牌框架保留版权；内嵌 BlockDrop 画面归原游戏权利人所有；所涉字体见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) |
| GitHub 社交预览图（OG） | `docs/assets/social-preview-quadblocks.png`（`1280×640`，SHA-256 前 12 位 `5c4c09a41bb6`） | 左侧「清风手札」排版引用锁定品牌资产 `L1`、`Tao.S + Z1` 与 `B1` 水彩底纹；右侧嵌入上述早期视频尾帧（`1600×1788` 缩略） | 品牌框架与签章归 `Tao-of-Sailing (航道 Tao.S)` 保留版权；内嵌 BlockDrop 画面归原游戏权利人所有；所涉字体见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) |
| 仓库亮/暗 2× 顶部横幅 | `banner-quadblocks-{light,dark}.png`（`2560×720`，托管于 `Tao-of-Sailing/Tao-of-Sailing/assets/banners/`） | 按「清风手札」规范基于锁定 `L1`、`Tao.S + Z1` 与 `B1` 晨雾水彩生成 | 品牌横幅保留版权；渲染字体 `LXGW WenKai`、`Source Sans 3`、`Noto Sans SC`、`Source Code Pro` 与 `Kaiyuan Small Seal Font` 遵循 **SIL OFL 1.1**，致谢见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) |
| 原生应用界面 | [AppKit 布局](App/App.swift)、系统控件、系统字体与代码定义颜色 | 本项目源码 | 仅交付代码，不打包字体文件 |
| 读图与回合单元测试 | [WindowTests.swift](Tests/WindowTests.swift)、[BlockTests.swift](Tests/BlockTests.swift)、[TurnTests.swift](Tests/TurnTests.swift) | 测试运行时在内存中生成的像素探针与合成棋盘 | 不含外部截图或用户存档 |
| 性能与落地统计 | 汇总数值，详见 [docs/VALIDATION.md](docs/VALIDATION.md) | 本机隔离测试汇总 | 不含原始日志、截图或私有目录 |

## 第三方运行期组件

Inquiline 0.16.0、Android/Redroid 系统镜像、Fedora 内核模块 `virtio_mmio.ko`、BlockDrop APK 与 OmniJev / Qwen3.5-0.8B 权重均由用户在首次准备阶段自行获取，不在本仓库分发。许可明细见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
