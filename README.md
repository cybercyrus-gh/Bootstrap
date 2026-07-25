<p align="center">
  <img src="./assets/readme/hero.svg" width="100%" alt="Bootstrap：可审计、可恢复的 macOS 开发工作站配置">
</p>

<p align="center">
  <a href="https://github.com/cybercyrus-gh/Bootstrap/actions/workflows/ci.yml"><img src="https://github.com/cybercyrus-gh/Bootstrap/actions/workflows/ci.yml/badge.svg" alt="CI 状态"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/github/license/cybercyrus-gh/Bootstrap?color=58a6ff" alt="MIT License"></a>
</p>

<p align="center">
  <strong>把一台新 Mac 配置成完整的开发与 AI 工作站，同时保留本机差异。</strong><br>
  Homebrew 安装软件，mise 管理开发语言，仓库提供经过审阅的配置源；部署前可预览，
  写入前会备份，写入后会验证。
</p>

<p align="center">
  <a href="#5-分钟开始">5 分钟开始</a> ·
  <a href="#选择部署范围">部署模式</a> ·
  <a href="#自动配置内容">配置清单</a> ·
  <a href="#直接交给-ai-部署">交给 AI</a> ·
  <a href="#安全边界">安全边界</a>
</p>

> [!IMPORTANT]
> 这是一个可审计的个人工作站配置，不是“对所有人都合适”的通用安装器。首次运行前，
> 请先查看 `./bin/deploy.sh plan`，并审阅
> [`Brewfile`](Brewfile)、[`config/mise.toml`](config/mise.toml) 和实际 diff。

## 它解决什么

Bootstrap 把散落在新电脑配置过程中的软件安装、语言版本、Git、编辑器、终端、
macOS defaults、AI Agent 与 MCP 整合成一条可检查的部署路径：

| 需求 | Bootstrap 的处理方式 |
| --- | --- |
| 软件和开发工具 | Homebrew `Brewfile` 统一声明，不运行 cleanup，不卸载额外软件 |
| Node/Python/Deno/pnpm | mise 固定全局基线；进入项目后按项目文件自动切换 |
| Git、编辑器和终端 | 从仓库复制配置，不使用 symlink，不覆盖身份与凭据 |
| Claude/Codex/Cursor/MCP | 只部署明确列出的规则、skills 和本地 MCP，不复制账号状态 |
| 多台 Mac 的本机差异 | 本机已修改文件会保留，并生成 `*.macos-bootstrap.new` 供合并 |
| 出现问题后的恢复 | 每次写入前生成本地备份，可按编号恢复配置 |

<p align="center">
  <img src="./assets/readme/workflow.svg" width="100%" alt="Bootstrap 从审阅配置、只读计划、备份复制到最终验证的部署流程">
</p>

## 5 分钟开始

### 1. 准备系统工具

全新 Mac 先安装 Apple Command Line Tools，系统会弹出确认窗口：

```bash
xcode-select --install
```

### 2. 克隆公开仓库

项目不会迁移或读取你的 GitHub 凭据：

```bash
git clone https://github.com/cybercyrus-gh/Bootstrap.git
cd Bootstrap
```

### 3. 先看计划

`plan` 只读取环境并列出软件、目标文件、macOS 改动和安全边界：

```bash
./bin/deploy.sh plan
```

### 4. 部署并验证

```bash
./bin/deploy.sh init
./bin/deploy.sh check
```

部署完成后重开终端。无人值守模式可使用 `./bin/deploy.sh init --yes`，但仅建议在
你已经审阅当前仓库版本时使用。

## 选择部署范围

不必每次都运行完整安装。选择与你当前目标最接近的入口：

| 目标 | 命令 | 是否安装软件 | 主要影响范围 |
| --- | --- | :---: | --- |
| 配置完整新电脑 | `./bin/deploy.sh init` | 是 | 软件、运行时、配置、macOS、AI/MCP |
| 应用已审阅的新版本 | `./bin/deploy.sh update` | 视需要 | 与完整配置相同，但不会自行执行 `git pull` |
| 只启用现有 Shell 工具 | `./bin/deploy.sh shell` | 否 | Shell、Starship、Bat、ripgrep、终端 Git |
| 只同步配置 | `./bin/deploy.sh sync` | 否 | 已管理配置；跳过软件、MCP 注册和 macOS |
| 只部署主题 | `./bin/deploy.sh themes` | 否 | iTerm2 与 btop 主题 |
| 检查完整状态 | `./bin/deploy.sh check` | 否 | 软件、文件、Git、macOS 与 MCP |
| 检查 Shell 状态 | `./bin/deploy.sh shell-check` | 否 | Shell 与终端 Git |

### 安全的 Shell-only 模式

如果 Starship、fzf、zoxide、direnv、eza、Bat、ripgrep、Git Delta 和 Zsh
增强已经安装，只需：

```bash
./bin/deploy.sh shell
./bin/deploy.sh shell-check
```

它不会配置编辑器、AI/MCP 或 macOS defaults，也不会安装或升级软件。脚本只在
`.zshrc` 中维护一个有边界的 source 区块，并给 `.gitconfig` 增加不含身份或凭据
的 include。遇到 symlink、不安全的父目录或损坏的标记区块时，会在任何写入前停止。

## 自动配置内容

### 软件与开发语言

- Homebrew CLI：Git、GitHub CLI、mise、uv、tmux、jq、ripgrep、fzf、direnv、
  yt-dlp、Yazi、lazygit、ShellCheck 等。
- GUI 与编辑器：VS Code、Cursor、Neovim、iTerm2、Ghostty、Claude Code、
  Codex CLI 和 JetBrains Mono Nerd Font。
- mise 全局基线：

| 工具 | 版本 | 用途 |
| --- | ---: | --- |
| Node.js | 24.14.0 | JavaScript 运行时与 GUI Agent 兼容桥接 |
| Python | 3.12.13 | Python 项目及隔离的 uv tool |
| Deno | 2.9.3 | TypeScript/JavaScript 运行时 |
| pnpm | 10.32.1 | Node 包管理器 |
| CodeGraph | 0.8.0 | 代码结构索引 MCP |
| agently-cli | 1.0.10 | Agent CLI |
| Chrome DevTools MCP | 1.6.0 | 隔离的 headless 浏览器 MCP |

Scrapling 0.4.11 和 Headroom 0.32.1 使用 mise Python 支持的独立 uv tool
环境；mcporter 0.12.3 使用固定 mise Node 和私有 npm prefix。

### Git、编辑器与终端

- Git 别名、提交模板、全局 ignore、Delta，以及 `git whathappened`。
- 保留本机现有的姓名、邮箱、签名、credential helper 和 `safe.directory`。
- VS Code/Cursor 设置、快捷键和扩展清单。
- Neovim 配置与按 Git commit 固定的插件。
- GitHub Dark Colorblind 风格的终端/CLI 主题，以及 Atuin、Bat、btop、Yazi、
  eza、Starship 和 Zsh 增强。

### macOS

- Finder 显示全部扩展名和路径栏。
- 网络卷与移动卷不写入 `.DS_Store`。
- 常见代码和配置文件默认使用 VS Code 打开。
- 不修改 Dock 布局、壁纸、隐私权限、登录项或键盘快捷键。

### AI Agent 与 MCP

完整部署会向检测到的 Claude Code/Desktop、Codex、Cursor 和 Grok 注册：

| MCP | 安装方式 | 设计取舍 |
| --- | --- | --- |
| CodeGraph | mise 固定版本 + 绝对路径 wrapper | GUI Agent 不依赖交互式 Shell PATH |
| Scrapling | mise Python + 隔离 uv tool | 包含 crawler、browser 与 MCP 功能 |
| Headroom | mise Python + 持久 uv tool | 避免每次启动重新解析环境 |
| Chrome DevTools | mise npm backend | 临时 headless profile，关闭统计和更新查询 |

部署会复制 Claude、Codex、Cursor 的全局规则，以及 `macos-bootstrap`、
`frontend-ui` 两套 skills。Agent 客户端配置采用“备份后合并”，不会整文件替换。
`./bin/check-ai-mcp.sh` 会验证绝对路径、真实 MCP 握手与各客户端注册状态。

高权限或第三方来源默认关闭：

```bash
./bin/install-ai-cli.sh --with-graphify
./bin/install-ai-cli.sh --with-jcode
./bin/install-ai-cli.sh --with-desktop-commander
```

JCode 使用第三方 Homebrew tap；Desktop Commander 可执行本地命令并访问文件系统，
两者都会再次确认。完整说明见 [`ai/mcp/README.md`](ai/mcp/README.md)。

## 直接交给 AI 部署

下面整段可直接发给 Claude Code、Cursor 或 Codex。独立文件版本位于
[`prompts/ai-deploy.md`](prompts/ai-deploy.md)，CI 会验证两份内容始终一致。

```text
你正在帮助我部署 Bootstrap。仓库是只读配置源，实际生效文件位于我的
Home 目录。你是部署者（CONSUMER），不是仓库维护者。

一、硬性边界

- 允许读取仓库、运行仓库已有的 bin/deploy.sh 及其子脚本、执行 Homebrew 和
  mise 的正常安装命令。
- 未经我明确要求，不得修改仓库文件，不得 git add/commit/push，不得创建临时
  脚本替代仓库已有脚本。
- 不得运行 brew bundle cleanup，不得卸载现有软件，不得执行 curl | sh 或其他
  动态远程脚本，不得复制或展示密钥、OAuth、SSH、.env、历史和 Agent 会话。
- 不得覆盖本机修改过的配置；出现 *.macos-bootstrap.new 时保留两份并报告。
- 不得自动启用 Desktop Commander、Graphify、JCode 或其他额外 MCP/第三方 tap。
- 任何恢复操作都必须先再次征得我同意。

二、定位和预检

1. 当前目录如果含 Brewfile、README.md 和 bin/deploy.sh，就将其作为 REPO_ROOT；
   否则只在以下位置查找：
   - $HOME/Code/Bootstrap
   - $HOME/Documents/Bootstrap
   - $HOME 下深度不超过 4 的名为 Bootstrap 的目录
2. 找不到时，告诉我需要先克隆
   https://github.com/cybercyrus-gh/Bootstrap.git，不要猜测其他仓库。
   这是公开仓库；不得复制、迁移或展示任何 GitHub 凭据。
3. 在 REPO_ROOT 中运行：
   - git status --short
   - git branch --show-current
   - git remote -v
   - git rev-parse HEAD
   - ./bin/deploy.sh plan
4. 如果仓库有未提交修改，不得拉取或部署；先报告具体文件并等待我决定。

三、判断任务

- 没有 ~/.local/state/macos-bootstrap 或我说“新电脑/首次安装”：首次部署。
- 已部署且我说“重新配置/修复”：重配。
- 我说“更新/拉最新版”：更新。
- 我说“只启用 Shell/终端工具”：Shell-only 配置，不安装软件。
- 我说“只同步配置”：仅同步，不安装软件。
- 我说“检查”：只运行 check。
- 我说“恢复”：先列出 backups，等我选中备份并确认后再 restore。
- 意图不明确时，只问我一个问题确认属于以上哪一种，不要先写入。

四、首次部署或重配

1. 根据 plan 用中文汇总：
   - 将安装的软件类别；
   - 将复制的配置目标；
   - Git、AI 凭据和本机差异如何保留；
   - macOS defaults 和文件关联的变化。
2. 只向我请求一次执行授权。
3. 获得授权后运行：
   cd "$REPO_ROOT"
   ./bin/deploy.sh init --yes
   ./bin/deploy.sh check

五、更新

1. 先只读检查远端：
   git fetch origin
   git log --oneline HEAD..origin/main
   git diff --stat HEAD..origin/main
   git diff HEAD..origin/main -- bin/ Brewfile config/ ai/ themes/ .github/
2. 解释脚本、软件、AI/MCP、shell 和 macOS 配置的实际变化及风险。不能只报告
   文件名。
3. 如果没有新提交，报告已是最新并停止。
4. 请求一次“拉取并应用这些更新”的授权。获得授权后运行：
   git pull --ff-only origin main
   ./bin/deploy.sh plan
   ./bin/deploy.sh update --yes
   ./bin/deploy.sh check

六、仅启用 Shell/终端工具

不要求已经完成首次部署。先确认所需工具已经安装，然后运行：
   ./bin/deploy.sh shell --yes
   ./bin/deploy.sh shell-check

这个流程不得安装软件，也不得配置编辑器、AI/MCP 或 macOS defaults。

七、仅同步配置

确认已经完成过首次部署，然后运行：
   ./bin/deploy.sh sync --yes
   ./bin/deploy.sh check

八、结果报告

最后必须报告：
- 当前仓库 commit；
- 成功安装或已存在的软件；
- 已复制配置和所有 *.macos-bootstrap.new 冲突；
- check 的通过/失败项；
- 仍需我亲自完成的登录、OAuth、系统权限或 App 首次启动步骤；
- 最近备份编号，以及发生问题时可用的 restore 命令。

不要把“脚本命令返回 0”当成唯一成功标准；必须检查 deploy.sh check 的结果。
```

## mise 如何自动切换版本

[`config/mise.toml`](config/mise.toml) 提供离开项目时使用的全局基线。进入包含
`.mise.toml`、`mise.toml`、`.tool-versions`、`.node-version` 或
`.python-version` 的项目后，mise 会按项目声明自动切换；离开项目后自动回到全局
版本，通常不需要手动操作。

## 更新与恢复

### 更新

先审阅远端变化，再应用：

```bash
git fetch origin
git log --oneline HEAD..origin/main
git diff HEAD..origin/main -- bin/ Brewfile config/ ai/ themes/ .github/
git pull --ff-only origin main
./bin/deploy.sh plan
./bin/deploy.sh update
./bin/deploy.sh check
```

仅同步已审阅的配置、跳过软件安装和 macOS/MCP 变更：

```bash
./bin/deploy.sh sync
```

Shell 启动性能诊断：

```bash
MACOS_BOOTSTRAP_PROFILE=1 zsh -i -l -c exit
```

### 恢复

```bash
./bin/deploy.sh backups
./bin/deploy.sh restore latest
```

恢复只处理项目管理的配置，不会自动卸载软件或改回 macOS defaults。恢复属于
显式破坏性操作，脚本会再次请求确认。

## 安全边界

- 不使用 symlink；仓库是配置源，Home 目录中的文件才是运行时配置。
- 不执行 `brew bundle cleanup`，不为匹配清单而卸载现有软件。
- Homebrew 安装脚本固定到 Git commit，并在执行前校验 SHA-256。
- 本机配置修改不会被静默覆盖；冲突写入 `*.macos-bootstrap.new`。
- SSH、GPG、云凭据、GitHub 登录、OAuth、API Token、`.env`、浏览器数据、
  历史和 Agent 会话不会进入仓库。
- Git 身份、credential helper、签名设置与现有 `safe.directory` 保持不变。
- 高权限 MCP 和第三方 tap 必须通过明确选项启用。
- CI 在 macOS 上运行 ShellCheck、语法检查、安全集成测试、冲突保留测试和恢复测试。

完整边界与审计材料：

- [`manifest/protected-paths.txt`](manifest/protected-paths.txt) — 永不复制或修改的路径。
- [`manifest/software.md`](manifest/software.md) — 默认管理与明确排除的软件。
- [`docs/reference-audit.md`](docs/reference-audit.md) — 参考项目的能力对照与安全取舍。
- [`SECURITY.md`](SECURITY.md) — 漏洞报告方式与部署安全规则。

## License

[MIT](LICENSE)
