# Bootstrap

一套完整、可审计、可恢复的个人 macOS 工作站配置。它参考
`stringke/dotfiles` 的“模板复制 + 部署脚本 + AI 操作协议”，并补齐 Git、编辑器、
macOS、AI Agent、MCP 和前端开发预设，同时修复覆盖配置、动态远程执行等风险。

## 核心设计

- **不用软链接**：配置从仓库复制到本机，本机修改不会污染仓库。
- **保留本机差异**：更新时只有未被本机修改的部署文件会自动更新；有差异就保留
  原文件，并生成 `*.macos-bootstrap.new` 供合并。
- **先备份再写入**：配置可通过 `restore` 恢复。
- **AI 可自动部署**：Claude Code、Cursor、Codex 可读取仓库规则和标准提示词，
  但仍必须在写入前获得一次授权。
- **不保存秘密**：凭据、OAuth、SSH、云配置、会话和历史不进入仓库。

## 一键部署

全新 Mac 先安装 Apple Command Line Tools（系统会弹出确认窗口）：

```bash
xcode-select --install
```

这是公开仓库，可直接通过 HTTPS 克隆；项目不会迁移任何 GitHub 凭据：

```bash
git clone https://github.com/cybercyrus-gh/Bootstrap.git
cd Bootstrap
```

先查看完整计划（只读）：

```bash
./bin/deploy.sh plan
```

确认后执行：

```bash
./bin/deploy.sh init
```

执行结束后重开终端，再检查：

```bash
./bin/deploy.sh check
```

无人值守模式可使用 `./bin/deploy.sh init --yes`。仅建议在你已经审阅过当前
仓库版本时使用。

## 只启用已安装的 Shell 工具

如果软件已经安装，只想启用 Starship、Zsh 增强、fzf、zoxide、direnv、eza、
Bat、ripgrep 和 Git Delta，不需要运行完整部署：

```bash
./bin/deploy.sh shell
./bin/deploy.sh shell-check
```

`shell` 不安装或升级软件，不配置编辑器、AI/MCP 和 macOS defaults。它只复制
Shell、Starship、Bat、ripgrep 和终端 Git 配置，在 `.zshrc` 中维护一个有边界
的 source 区块，并给 `.gitconfig` 增加一个不包含身份或凭据的 Git include。
所有改动会先保存到权限为 `0700` 的本地备份目录；本机已有差异仍会保留并生成
`*.macos-bootstrap.new`。目标文件、父目录或 `.zshrc` 标记区块不安全时，会在
任何配置写入前停止。

## 直接交给 AI 部署

下面整段可以直接发给 Claude Code、Cursor 或 Codex。独立文件版本位于
[`prompts/ai-deploy.md`](prompts/ai-deploy.md)。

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

## 自动配置内容

- 缺少 Homebrew 时，下载并校验仓库中固定版本的官方安装脚本后再执行。
- 使用 Brewfile 安装开发 CLI、VS Code、Cursor、Neovim、iTerm2、Ghostty、
  Claude Code、Codex CLI、字体和终端工具；不会运行 cleanup 或删除现有软件。
- 通过 mise 安装并设为全局默认：
  - Node.js 24.14.0
  - Python 3.12.13
  - Deno 2.9.3
  - pnpm 10.32.1
  - codegraph 0.8.0
  - agently-cli 1.0.10
  - mcporter 0.12.3
- 使用 mise Python 和独立 uv tool 环境安装 Scrapling 0.4.11、Headroom
  0.32.1；通过 mise 固定 Chrome DevTools MCP 1.6.0。
- 为 GUI Agent 部署经 mise Node 24.14.0 启动的 `npx` 兼容桥接器，避免插件
  内置 MCP 因找不到交互式 shell 的 PATH 而失效。
- 配置 Git 别名、提交模板、全局 ignore、delta，以及 `git whathappened`；
  姓名、邮箱、签名与 credential helper 保持本机原值。
- 复制 VS Code/Cursor 设置、快捷键和扩展清单。
- 复制 Neovim 设置，并按 Git commit 固定插件。
- 安装统一的 GitHub Dark Colorblind 终端/编辑器主题，以及 Atuin、Bat、btop、
  Yazi、eza、lazygit、direnv、Zsh 补全/建议/高亮等交互式工具。
- 设置 Finder 开发者选项，并把常见代码/配置文件默认绑定到 VS Code。
- 部署 Claude、Codex、Cursor 全局规则和 `macos-bootstrap`、`frontend-ui`
  两套 skills。
- 向检测到的 Claude Code/Desktop、Codex、Cursor、Grok 注册 CodeGraph、
  Scrapling、Headroom 和隔离 headless 模式的 Chrome DevTools MCP；同名注册
  会覆盖可被客户端覆盖的旧插件定义。
- `./bin/check-ai-mcp.sh` 会检查绝对路径、四个 MCP 的真实握手，以及各 Agent
  的注册状态；`deploy.sh check` 会自动调用它。
- 提供 Graphify、JCode 的明确可选安装，不默认开启高权限 Desktop Commander。

项目目录中的 `.mise.toml`、`mise.toml`、`.tool-versions`、`.node-version`、
`.python-version` 等文件仍可让 mise 按项目自动切换版本；离开项目后自动回到
这里设置的全局版本，通常不需要手动切换。

## 恢复

查看已有备份：

```bash
./bin/deploy.sh backups
```

恢复最近一次配置（不卸载已经安装的软件）：

```bash
./bin/deploy.sh restore latest
```

恢复配置不会自动卸载软件或改回 macOS defaults。

## AI 与 MCP

基础 AI CLI、CodeGraph、Scrapling、Headroom 和 Chrome DevTools MCP 会随完整
部署配置。Python MCP 使用 mise 管理的 Python 和独立 uv tool 环境，不依赖
Homebrew Python；Chrome DevTools 使用临时隔离的 headless 浏览器，并关闭使用
统计、CrUX 查询和更新检查。配置完成后需要彻底退出并重新打开相关桌面 Agent。
可选项：

```bash
./bin/install-ai-cli.sh --with-graphify
./bin/install-ai-cli.sh --with-jcode
./bin/install-ai-cli.sh --with-desktop-commander
```

JCode 使用第三方 Homebrew tap，因此会再次确认。Desktop Commander 可执行
本地命令并访问文件系统，只能通过明确选项开启，也会再次确认。MCP 取舍见
[`ai/mcp/README.md`](ai/mcp/README.md)。

## 安全边界

项目只管理清单中明确列出的规则和 skills，不复制整个 `.claude`、`.codex` 或
`.agents`。SSH、云凭据、OAuth、API Token、`.env`、浏览器数据、历史和 Agent
会话始终排除。

完整清单见 [`manifest/protected-paths.txt`](manifest/protected-paths.txt)。
当前机器的软件迁移范围见
[`manifest/software.md`](manifest/software.md)。
参考项目的取舍与安全审计摘要见
[`docs/reference-audit.md`](docs/reference-audit.md)。

## 更新

先审阅差异，再执行：

```bash
git fetch origin
git log --oneline HEAD..origin/main
git diff HEAD..origin/main -- bin/ Brewfile config/ ai/ themes/ .github/
git pull --ff-only origin main
./bin/deploy.sh plan
./bin/deploy.sh update
```

不要只看变更文件名；安装脚本和 shell 配置的内容本身必须审阅。

仅同步已审阅的配置、跳过软件安装和 macOS/MCP 变更：

```bash
./bin/deploy.sh sync
```

Shell 启动性能诊断：

```bash
MACOS_BOOTSTRAP_PROFILE=1 zsh -i -l -c exit
```
