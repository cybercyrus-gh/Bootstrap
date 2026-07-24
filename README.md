# macOS Bootstrap

一套可审计、可恢复的 macOS 开发环境配置。它以 Homebrew 管理系统软件，以
[mise](https://mise.jdx.dev/) 管理 Node.js、Python、Deno、pnpm 等开发运行时。

## 一键使用

在新 Mac 上先克隆私有仓库：

```bash
git clone https://github.com/cybercyrus-gh/macos-bootstrap.git
cd macos-bootstrap
```

先查看会发生什么（只读）：

```bash
./bin/bootstrap plan
```

确认后执行：

```bash
./bin/bootstrap apply
```

执行结束后重开终端，再检查：

```bash
./bin/bootstrap doctor
```

无人值守模式可使用 `./bin/bootstrap apply --yes`。仅建议在你已经审阅过当前
仓库版本时使用。

## 它会做什么

- 缺少 Homebrew 时，下载并校验仓库中固定版本的官方安装脚本后再执行。
- 使用 `brew bundle install` 补齐基础工具；不会运行 `brew bundle cleanup`，
  也不会删除现有软件。
- 通过 mise 安装并设为全局默认：
  - Node.js 24.14.0
  - Python 3.12.13
  - Deno 2.9.3
  - pnpm 10.32.1
  - codegraph 0.8.0
  - agently-cli 1.0.10
  - mcporter 0.11.3
- 将一小段受管理配置加入 `~/.zshrc`，不会替换整个文件。
- 每次修改前备份到 `~/.local/state/macos-bootstrap/backups/`。

项目目录中的 `.mise.toml`、`mise.toml`、`.tool-versions`、`.node-version`、
`.python-version` 等文件仍可让 mise 按项目自动切换版本；离开项目后自动回到
这里设置的全局版本，通常不需要手动切换。

## 恢复

查看已有备份：

```bash
./bin/bootstrap backups
```

恢复最近一次配置（不卸载已经安装的软件）：

```bash
./bin/bootstrap restore latest
```

## 安全边界

该项目刻意不管理或提交：

- `~/.ssh`、`~/.gnupg` 和任何密钥；
- `~/.config/gh`、`~/.config/gcloud`、AWS 凭据；
- `~/.codex`、`~/.claude`、`~/.agents`；
- Git 用户姓名、邮箱、签名和 credential helper；
- API Token、`.env`、浏览器与应用数据。

完整清单见 [`manifest/protected-paths.txt`](manifest/protected-paths.txt)。
当前机器的软件迁移范围见
[`manifest/software.md`](manifest/software.md)。
参考项目的取舍与安全审计摘要见
[`docs/reference-audit.md`](docs/reference-audit.md)。

## 更新

先审阅差异，再执行：

```bash
git pull --ff-only
git diff HEAD@{1} -- bin/ Brewfile config/
./bin/bootstrap plan
./bin/bootstrap apply
```

不要只看变更文件名；安装脚本和 shell 配置的内容本身必须审阅。
