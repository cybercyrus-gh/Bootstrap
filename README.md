# macOS Bootstrap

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

在新 Mac 上先克隆私有仓库：

```bash
git clone https://github.com/cybercyrus-gh/macos-bootstrap.git
cd macos-bootstrap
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

也可以把 [`prompts/ai-deploy.md`](prompts/ai-deploy.md) 中的提示词直接发给
Claude Code、Cursor 或 Codex，让它们按同一套流程执行。

## 自动配置内容

- 缺少 Homebrew 时，下载并校验仓库中固定版本的官方安装脚本后再执行。
- 使用 Brewfile 安装开发 CLI、VS Code、Cursor、Neovim、iTerm2、Claude Code、
  Codex CLI、字体和终端工具；不会运行 cleanup 或删除现有软件。
- 通过 mise 安装并设为全局默认：
  - Node.js 24.14.0
  - Python 3.12.13
  - Deno 2.9.3
  - pnpm 10.32.1
  - codegraph 0.8.0
  - agently-cli 1.0.10
  - mcporter 0.11.3
- 配置 Git 别名、提交模板、全局 ignore、delta，以及 `git whathappened`；
  姓名、邮箱、签名与 credential helper 保持本机原值。
- 复制 VS Code/Cursor 设置、快捷键和扩展清单。
- 复制 Neovim 设置，并按 Git commit 固定插件。
- 安装 iTerm2、btop、Starship 主题和交互式 shell 工具。
- 设置 Finder 开发者选项，并把常见代码/配置文件默认绑定到 VS Code。
- 部署 Claude、Codex、Cursor 全局规则和 `macos-bootstrap`、`frontend-ui`
  两套 skills。
- 通过 CodeGraph CLI 向检测到的 Claude/Cursor/Codex 客户端注册本地 MCP。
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

基础 AI CLI 与 CodeGraph MCP 会随完整部署配置。可选项：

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
git pull --ff-only
git diff HEAD@{1} -- bin/ Brewfile config/ ai/ themes/
./bin/deploy.sh plan
./bin/deploy.sh update
```

不要只看变更文件名；安装脚本和 shell 配置的内容本身必须审阅。
