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

## Communication & Credits

- **Bugs & verification reports:** Open an Issue in this repository.
- **General discussion:** Join [Tao-of-Sailing Discussions](https://github.com/Tao-of-Sailing/Tao-of-Sailing/discussions).
- **Security issues:** Follow [SECURITY.md](SECURITY.md) via GitHub Private Vulnerability Reporting.
- **Maintainer:** [Tao-of-Sailing](https://github.com/Tao-of-Sailing)
- **Packaging & audit collaboration:** OpenAI Codex and Google Antigravity
