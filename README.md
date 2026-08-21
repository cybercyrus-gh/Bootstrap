<p align="center">
  <img src="./assets/readme/hero.svg" width="100%" alt="macOS Workstation Bootstrap：把新 Mac 配置成可审阅、可恢复的开发工作站">
</p>

<p align="center">
  <a href="https://github.com/cybercyrus-gh/Bootstrap/actions/workflows/ci.yml"><img src="https://github.com/cybercyrus-gh/Bootstrap/actions/workflows/ci.yml/badge.svg" alt="CI 状态"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/github/license/cybercyrus-gh/Bootstrap?color=58a6ff" alt="MIT License"></a>
</p>

把一台新 Mac 配置成一致、可检查、可恢复的开发工作站。它适合重装电脑、维护
多台 Mac，或希望统一 Homebrew 软件、mise 运行时、Shell、Git 和编辑器配置的开发者。

> [!IMPORTANT]
> 这是一个可 fork、可审阅的个人工作站配置，不是面向所有人的通用安装器。
> 第一次运行前，请先执行只读的 `./bin/deploy.sh plan`，并审阅
> [`Brewfile`](Brewfile) 与 [`config/mise.toml`](config/mise.toml)。

## 30 秒看懂

```text
Homebrew   → 安装命令行工具、编辑器和终端应用
mise       → 固定 Node、Python、pnpm 和开发 CLI 版本
config/    → 保存 Shell、Git、编辑器和终端配置源
deploy.sh  → 预览、备份、复制、验证和恢复
```

核心流程只有三步：

```bash
./bin/deploy.sh plan   # 只读预览：软件、目标文件、macOS 改动和安全边界
./bin/deploy.sh init   # 确认后安装并部署
./bin/deploy.sh check  # 验证真实环境，而不只看命令退出码
```

`plan` 会先给出实际影响范围：

```text
Packages       Homebrew 工具、编辑器、终端、Codex CLI
Runtimes       Node.js、Python、pnpm 和固定版本的开发 CLI
Configuration  Shell、Git、VS Code、Cursor、Neovim、终端和 Agent 规则
macOS          Finder 开发者设置与 VS Code 文件关联
Safety         不复制密钥、不执行 cleanup、本机修改不会被静默覆盖
```

## 适合谁

| 适合 | 不太适合 |
| --- | --- |
| 初始化新 Mac 或恢复开发环境 | Windows 或 Linux |
| 让多台 Mac 保持相近的工具基线 | 希望盲目执行陌生安装脚本 |
| 愿意 fork 后维护自己软件清单的开发者 | 希望获得完全通用、零取舍的 dotfiles |
| 在意预览、备份、冲突保留和恢复 | 不使用 Homebrew 或 mise 的环境 |

这个仓库最适合作为模板：fork 后删掉不需要的软件和配置，再把它作为自己的工作站
配置源。仓库本身不会读取或迁移 GitHub 凭据。

## 它与普通 dotfiles 有什么不同

| 常见问题 | Bootstrap 的处理方式 |
| --- | --- |
| 不知道脚本会改什么 | `plan` 在写入前列出软件、目标文件和系统设置 |
| 配置更新覆盖本机修改 | 保留原文件，另写 `*.macos-bootstrap.new` 供手动合并 |
| symlink 让仓库与运行时耦合 | 配置复制到 Home 目录；运行时不依赖 Git checkout |
| 安装成功但环境不可用 | `check` 验证命令、文件、Git include、macOS 和 MCP 状态 |
| 出现问题难以恢复 | 每次写入前创建编号备份，可选择恢复 |
| 软件清单误删已有工具 | 从不执行 `brew bundle cleanup`，也不卸载额外软件 |

<p align="center">
  <img src="./assets/readme/workflow.svg" width="100%" alt="从审阅配置、只读计划、备份复制到最终验证的 Bootstrap 部署流程">
</p>

## 快速开始

全新 Mac 先安装 Apple Command Line Tools：

```bash
xcode-select --install
```

然后克隆并预览：

```bash
git clone https://github.com/cybercyrus-gh/Bootstrap.git
cd Bootstrap
./bin/deploy.sh plan
```

确认 [`Brewfile`](Brewfile)、[`config/mise.toml`](config/mise.toml) 和计划输出符合
预期后再部署：

```bash
./bin/deploy.sh init
./bin/deploy.sh check
```

部署完成后重开终端。`./bin/deploy.sh init --yes` 适合已经审阅过当前 commit 的
无人值守场景，不建议对陌生版本直接使用。

## 选择部署范围

| 目标 | 命令 | 安装软件 | 影响范围 |
| --- | --- | :---: | --- |
| 配置完整新电脑 | `./bin/deploy.sh init` | 是 | 软件、运行时、配置、macOS、AI/MCP |
| 应用已审阅的新版本 | `./bin/deploy.sh update` | 视需要 | 与完整配置相同；不会自行执行 `git pull` |
| 只启用已有 Shell 工具 | `./bin/deploy.sh shell` | 否 | Shell、Starship、Bat、ripgrep、终端 Git |
| 只同步配置 | `./bin/deploy.sh sync` | 否 | 配置文件；跳过软件、MCP 注册和 macOS |
| 只部署主题 | `./bin/deploy.sh themes` | 否 | iTerm2、Ghostty、btop、Starship、Yazi、Bat |
| 检查完整状态 | `./bin/deploy.sh check` | 否 | 软件、配置、Git、macOS、MCP |
| 检查 Shell 状态 | `./bin/deploy.sh shell-check` | 否 | Shell 与终端 Git |

如果软件已经安装，只想启用终端体验：

```bash
./bin/deploy.sh shell
./bin/deploy.sh shell-check
```

Shell-only 模式不会安装软件，也不会触碰编辑器、AI/MCP 或 macOS defaults。

## 默认管理什么

### 软件与运行时

- Homebrew CLI：Git、GitHub CLI、mise、uv、tmux、ripgrep、fzf、direnv、Yazi、
  lazygit、ShellCheck 等。
- 编辑器与终端：VS Code、Cursor、Neovim、iTerm2、Ghostty、Codex CLI 和
  JetBrains Mono Nerd Font。
- mise 基线：Node.js 24.14.0、Python 3.12.13、pnpm 10.32.1，以及固定版本的
  CodeGraph、agently-cli 和 Chrome DevTools MCP。

完整软件边界见 [`manifest/software.md`](manifest/software.md)。Claude Code/Desktop
与 Deno 默认不安装；如果用户自行安装受支持的 Agent 客户端，MCP 脚本只会接入
检测到的客户端，不复制账号状态。

### 配置与系统

- Shell、Starship、Atuin、Bat、ripgrep、btop、Yazi、Ghostty 和终端主题。
- Git 别名、Delta、提交模板和全局 ignore；保留姓名、邮箱、签名和凭据配置。
- VS Code/Cursor 设置与扩展清单、Neovim 配置及按 commit 固定的插件。
- Finder 显示扩展名和路径栏，避免网络卷写入 `.DS_Store`，常见代码文件关联到
  VS Code。
- 不修改 Dock、壁纸、隐私权限、登录项或键盘快捷键。

### AI 与 MCP

完整部署会安装本地 MCP 工具，并向检测到的 Codex、Cursor、Grok 或其他受支持客户端
注册绝对路径。高权限或第三方来源的 Desktop Commander、Graphify 和 JCode 默认关闭。

详细安装方式、安全取舍和手动启用命令见 [`ai/mcp/README.md`](ai/mcp/README.md)。
如果希望让本地编码 Agent 协助部署，直接发送
[`prompts/ai-deploy.md`](prompts/ai-deploy.md) 中的提示词，无需从主页复制长文本。

## 更新与恢复

先审阅远端变化，再更新：

```bash
git fetch origin
git log --oneline HEAD..origin/main
git diff HEAD..origin/main -- bin/ Brewfile config/ ai/ themes/ .github/
git pull --ff-only origin main
./bin/deploy.sh plan
./bin/deploy.sh update
./bin/deploy.sh check
```

列出并恢复配置备份：

```bash
./bin/deploy.sh backups
./bin/deploy.sh restore latest
```

恢复只处理本项目管理的配置，不会卸载软件，也不会自动改回 macOS defaults。

## 安全边界

- 不使用 symlink；Home 目录中的复制文件才是运行时配置。
- 不执行 `brew bundle cleanup`，不为匹配清单而卸载软件。
- Homebrew 安装脚本固定到 Git commit，并在执行前验证 SHA-256。
- 本机修改不会被静默覆盖；冲突写入 `*.macos-bootstrap.new`。
- 不复制 SSH、GPG、OAuth、API Token、`.env`、浏览器数据、历史或 Agent 会话。
- 高权限 MCP 和第三方 tap 必须通过明确选项启用。
- CI 在 macOS 14 上执行 ShellCheck、语法检查、安全集成、冲突保留和恢复测试。

完整审计材料：

- [`manifest/protected-paths.txt`](manifest/protected-paths.txt) — 永不复制或修改的路径。
- [`manifest/software.md`](manifest/software.md) — 默认管理与明确排除的软件。
- [`docs/reference-audit.md`](docs/reference-audit.md) — 能力对照与安全取舍。
- [`SECURITY.md`](SECURITY.md) — 漏洞报告方式与部署安全规则。

## 兼容性

- 仅支持 macOS。
- 启动脚本接受 Apple Silicon (`arm64`) 和 Intel (`x86_64`)。
- CI 当前在 macOS 14 上验证；其他 macOS 版本应先运行 `plan` 并审阅实际输出。

## 自定义自己的版本

1. Fork 这个仓库。
2. 在 [`Brewfile`](Brewfile) 删除不需要的软件。
3. 在 [`config/mise.toml`](config/mise.toml) 调整语言和 CLI 版本。
4. 审阅 `config/`、`ai/`、`themes/` 与 macOS defaults。
5. 运行 `./bin/deploy.sh plan`，确认后再部署。

## License

[MIT](LICENSE)
