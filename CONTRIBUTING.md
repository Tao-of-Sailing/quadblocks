# Contributing to QuadBlocks

Thanks for your interest in **QuadBlocks**.

## Local Checks Before Opening a Pull Request

Run the portable check on any platform with Python 3 (on macOS with Swift it also runs controller unit tests):

```bash
python3 scripts/verify.py
```

On Apple Silicon macOS with the build environment prepared:

```bash
./doctor.command
./test.command
./build.command
```

To verify four-VM execution on disposable temporary disks:

```bash
python3.13 Tests/live.py
```

## Guidelines

- Keep `Engine/Android/`, `Runtime/Bridge/`, `Runtime/Engine.swift`, `Game/*.swift`, `Model/`, and `Tests/` focused and minimal in behavior changes; include unit tests when touching controller logic.
- Preserve disk isolation (`QB_RUN` for `--measure`), model network sandboxing (`(deny network*)`), APK/source SHA-256 pinning, and manual takeover semantics.
- Keep committed files free of personal paths, credentials, APKs, Android disks, model weights, raw logs, and unreviewed binaries.
- Keep claims in `README.md`, `README.zh-CN.md`, and `docs/VALIDATION.md` aligned with actual measured runs.

## Forks & Branding

Source code is licensed under **Apache-2.0**. If you distribute a modified public fork, choose a separate project name and replace Tao-of-Sailing brand assets as described in [BRAND_POLICY.md](BRAND_POLICY.md).

## Communication & Collaboration Credits

- **Bugs & verification reports:** Open an Issue in this repository.
- **General discussion:** Join [Tao-of-Sailing Discussions](https://github.com/Tao-of-Sailing/Tao-of-Sailing/discussions).
- **Security issues:** Follow [SECURITY.md](SECURITY.md) via GitHub Private Vulnerability Reporting.

### Upstream Foundations

- **[Inquiline](https://github.com/inquiline-app/inquiline)** (`0.16.0`, Apache-2.0) — Android 15 disk image, bridge protocol, frame/control reference (`Runtime/Bridge/`), and MoltenVK / gfxstream / slirp runtime libraries.
- **[libkrun](https://github.com/libkrun/libkrun)** (`2.0.0`, Apache-2.0) — Lightweight Rust virtualization foundation underlying `zjr`.
- **[OmniJev](https://github.com/tinnel123666888/OmniJev)** ([site](https://omnijev.net/) · [OmniJev-0.8B adapter](https://huggingface.co/tinnel123/OmniJev-0.8B)) & **[Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B)** (Apache-2.0) — Local inference code, adapter (Beijing Zhongguancun Academy, Institute of Automation of the Chinese Academy of Sciences, and Zevo), and base model.
- **[BlockDrop](https://github.com/brandonp2412/BlockDrop)** (`1.0.82 / 792`, MIT) — Open-source Android falling-blocks game used as the control target.

### Collaborators

- **Maintainer:** [Tao-of-Sailing](https://github.com/Tao-of-Sailing)
- **Engineering, packaging & audit collaboration:** OpenAI Codex ([`@codex`](https://github.com/codex))
- **Open-source compliance, documentation & release collaboration:** Google Antigravity / Gemini (credited in GitHub's Contributors list via [`@gemini-code-assist`](https://github.com/gemini-code-assist))
