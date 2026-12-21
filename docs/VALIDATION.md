# 验证记录

## 2026-12-20 源码交付与四开实测

测试环境：Apple M5、32 GiB 统一内存、macOS 26.6；Swift 6.3.3、Rust 1.100.1、Python 3.13.17；Inquiline 0.16.0、Android 15、BlockDrop 1.0.82（792）与本地 OmniJev 模型。测试期间同机另有两个无关 Android 实例在后台运行。

| 检查项 | 执行方式与结果 |
| --- | --- |
| 交付目录自检 | `python3 scripts/verify.py` 通过：清单、UTF-8 无 BOM、隐私模式、相对链接、Python 语法、入口与 APK 摘要锁定、`QB_RUN` 隔离、模型禁网、许可原文摘要与 Swift 控制器测试 |
| 隔离副本构建 | 在独立临时目录从交付源码构建，复用已下载工具链、Cargo 缓存、校验过的依赖归档与空白盘模板，未复用预编译主程序、Rust target 或用户存档 |
| 依赖与单元测试 | `./doctor.command`、`./test.command` 通过，覆盖模型弃选与核准、超时快算、过期回复拦截、四路轮询、换连接、交还后再接管、全停及结算页防连点；100 步合成几何回归消 39 行 |
| 阻断外网编译 | 加载 `scripts/env.sh` 并在阻断外部 IP 出站的沙盒内执行 `python3.13 -B Engine/Android/dependencies.py` 与 `./build.command`，Rust 与 Swift 源码编译成功，`codesign --verify --deep --strict dist/QuadBlocks.app` 通过 |
| 隔离参数检查 | 未设置 `QB_RUN` 直接以 `--measure` 启动，退出码为 `2`，不会回退到用户存档盘 |
| 实机四开验收 | `python3.13 -B Tests/live.py` 在四张临时 APFS 克隆盘上完成验收并正常退出 |

### 四窗验收数据

四台虚拟机全部就绪后开始计时，达标条件为每窗至少核实 5 次 Jev 落地且至少核实 1 行消行（单一候选获模型核准计入 Jev；弃选、排队超过 5.5 秒或顶行达到 9 时可采用几何快算）。

| 窗口 | 核实落地 | Jev | 快算 | 核实消行 | 收到帧数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 13 | 5 | 8 | 2 | 206 |
| 2 | 13 | 8 | 5 | 4 | 234 |
| 3 | 13 | 5 | 8 | 4 | 260 |
| 4 | 13 | 7 | 6 | 4 | 289 |
| 合计 | 52 | 25 | 27 | 14 | 989 |

```text
RESULT PASS [[13, 5, 2], [13, 8, 4], [13, 5, 4], [13, 7, 4]]
```

- **耗时与响应**：四窗就绪 `41.43 s`，接管后 `27.30 s` 达标。模型共返回 `52` 次回复（独立于落地计数），首答 `7.43 s`；后续 `51` 次从请求到回调的中位数为 `196 ms`，P95 为 `226 ms`（零基下标 `floor(0.95 × (n - 1))`）。
- **内存采样**：每约 `5 s` 采样主程序、四个引擎及模型共六个进程的物理足迹之和，峰值 `16.06 GB`（十进制；受共享页、压缩与交换影响）。
- **画面指标**：四路合计收到 `989` 帧，呈现回调计数均为 `0`，因此本轮未得出有效显示帧率与呈现延迟。

## 历史基线

同日较早的独立混合版在同一台机器上通过四开验收：核实落地 `38` 次（Jev `23`、快算 `15`），核实消行 `8` 行，后续响应中位数 `191 ms`，六进程物理足迹采样峰值 `16.01 GB`。仓库首屏 5 秒动图（标题「四窗方块」）录自早期版本，与两次验收局彼此独立；各局方块序列与运行时长随机，横向仅作各自完成度记录。

## 2026-12-21 公开发布整理与线上复验

- 源码仓迁移至独立公开仓库目录并初始化干净 Git 历史（首发提交 `4e5f3d6` / 标签 `v1.0.0`），补齐逐字节官方 `Apache-2.0` `LICENSE`、`NOTICE`、`BRAND_POLICY.md`、`CONTRIBUTING.md`、`SECURITY.md`、中英双语 `README`、`docs/media/four-android-windows.gif`、`docs/assets/social-preview-quadblocks.png` 与 `App/App.swift` 零外网「关于与许可」菜单弹窗。
- 核心目录 `Engine/Android/`、`Runtime/Bridge/`、`Runtime/Engine.swift`、`Game/`、`Model/`、`Tests/` 与原始交付件逐文件比对零改动。
- **本地验证**：`python3 scripts/verify.py` 全部通过（含 5 组 Swift 控制器测试与 100 步几何回归消 39 行）；`swiftc -target arm64-apple-macosx14.0 -O -whole-module-optimization -warnings-as-errors` 全量编译通过；`audit_repo.py` 扫描 59 文件（8 Markdown），`0 warnings, 0 errors`；隐私、禁用 AI 腔与 Emoji 扫描 0 命中。
- **线上复验**：12 个仓库/raw 资源 URL（含 `banner-quadblocks-{light,dark}.png`、`L1`、`Tao.S + Z1`、`four-android-windows.gif`、`social-preview-quadblocks.png`、`README.zh-CN.md`、`v1.0.0` Release 与 `Tao-of-Sailing` 主页）均返回 HTTP `200`；GitHub 识别 SPDX 为 `Apache-2.0`；`gh release download v1.0.0` 与 `shasum -a 256 -c` 回环校验双双 `OK`；浏览器在 `1440×900`、`768×1024`、`375×812` 三档宽度复验无破图、无横向溢出。

## 2026-12-21 `v1.1.0-preview.1` 瘦壳打包与解耦四开实测

- **架构调整（方案 A）**：`Engine/Android/init.rs` 移除 `include_bytes!("virtio_mmio.ko")`，改为启动期读取 initramfs 内的 `/virtio_mmio.ko`；`Engine/Android/src/main.rs` 支持 `QB_BOOT_CPIO`；新增纯标准库 `scripts/bootstrap.py`（内置 SVR4 `newc` `cpio` 打包与 SHA-256 校验）与 `App/Setup.swift` 首次启动准备窗口；`Engine/build.sh` 启用 `CARGO_ENCODED_RUSTFLAGS` 路径重映射与 `-C strip=symbols`。
- **瘦壳包审计**：`dist/QuadBlocks.app` 总计 `4.2 MB`（归档 `quadblocks-1.1.0-preview.1-macos-arm64-adhoc.zip` 为 `1.5 MB`）。`ditto -x -k` 解包后 `codesign --verify --deep --strict` 通过，`zjr` 保留 `com.apple.security.hypervisor = true`；三枚二进制（`QuadBlocksDesktop`、`zjr`、`init`）`strings` 扫描零本机绝对路径残留；包内零 `.ko`、零 `boot.cpio`、零 APK、零虚拟盘、零模型权重；`init` 无 `.modinfo` / `license=GPL`。
- **解耦版四开实测（同机 Apple M5、`32 GiB`、macOS `26.6`）**：`python3.13 -B Tests/live.py` 通过（`RESULT PASS [[13, 7, 1], [12, 8, 4], [13, 5, 3], [13, 7, 4]]`）：四窗就绪 `36.51 s`，接管后 `27.83 s` 达标，核实落地 `51` 块（Jev `27` + 快算 `24`）、消行 `12` 行；六进程物理足迹采样峰值 `16.00 GB`（十进制，`16,000,768,296` 字节）；收到 `967` 帧（呈现回调 `21 / 41 / 45 / 23`，短局采样不作为持续显示帧率基准）。
- **本轮仍未验证**：空白第二台 Mac 双击瘦壳包完整跑完首次联网下载/制盘（含 `SetupWindowController` 端到端 UI 流程）、自定义 Inquiline 路径拾取 UI、`macOS 14` 最低系统、低于 `32 GiB` 内存、Developer ID 签名与 Apple 公证。

## 尚未实测的环境与项目

- 第二台无缓存 Mac 从零联网准备与构建、非默认 Inquiline 路径、`macOS 14` 最低系统版本、低于 32 GiB 的其他内存规格及 PowerShell 调用入口。
- 长时间稳定性、固定可见性下的持续显示帧率与呈现延迟、人工全套键鼠交互、无障碍及多屏缩放。
- Developer ID 正式签名与 Apple 公证。
