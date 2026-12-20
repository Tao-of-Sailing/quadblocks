# Security Policy / 安全策略

## Reporting a Vulnerability / 漏洞上报

Please report security issues privately through GitHub **Private Vulnerability Reporting**:

- Open the **Security** tab at `https://github.com/Tao-of-Sailing/quadblocks/security` and select **Report a vulnerability**.

请勿在公开 Issue 或 Discussions 中披露漏洞细节；统一通过本仓库 **Security** 标签页的私密漏洞上报入口提交（遵循维护者隐私原则，不设公开安全邮箱）。

## Public Issue Hygiene / 公开反馈脱敏要求

When filing a bug report or test log, omit:

- Local absolute paths containing usernames or private directories;
- Saved Android disks (`Application Support/QuadBlocksStandalone/792/*`), APKs, or model weights;
- Unredacted machine logs, screenshots showing unrelated desktop windows, or personal credentials.

## Security Design Boundaries / 安全边界说明

- **Model sandboxing:** `Model/JevWorker.swift` launches the local Python worker under macOS `sandbox-exec` with `(deny network*)`. Daily inference runs over local pipes without cloud tokens or automatic cloud fallback.
- **Temporary test isolation:** `Tests/live.py` passes `QB_RUN` to run `--measure` exclusively on disposable APFS clones under `/tmp`. Starting `--measure` without `QB_RUN` exits with code `2`.
- **Network during setup:** `./prepare.command` downloads pinned upstream sources, F-Droid BlockDrop APK, Python packages, and Hugging Face model weights over HTTPS and verifies recorded digests/signatures.
- **Local signing status:** `./build.command` applies an ad-hoc signature (`codesign --sign -`). Official Developer ID signing and Apple notarization are currently unconfigured.

## Operating-System Trust Prompts

Keep macOS Gatekeeper enabled. Verify downloaded source archive checksums against the official Release `.sha256` file and inspect scripts before executing them locally.
