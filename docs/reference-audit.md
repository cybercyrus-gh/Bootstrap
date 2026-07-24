# 与 stringke/dotfiles 的详细对照

对照对象为 [`stringke/dotfiles`](https://github.com/stringke/dotfiles) 提交
`9f9796ff61ad0c501877d82ec876e491ed518d3e`。截至复核时，该提交仍是远端
`main`，仓库共有 29 个已跟踪文件。这里比较实际文件和脚本，不以项目介绍代替
实现。

## 能力对照

| 能力 | 参考项目 | macos-bootstrap | 结论 |
| --- | --- | --- | --- |
| 部署模型 | 模板复制；Git 配置例外，直接 include 仓库文件 | 所有生效配置均复制到 Home；不引用仓库、不使用软链接 | 保留复制思想，消除唯一例外 |
| 本机差异 | 核心 shell/mise 直接覆盖；其他文件存在即永远跳过 | 已部署且未本地修改的文件可更新；本地修改生成 `.macos-bootstrap.new` | 本项目更适合多机器差异 |
| 备份与恢复 | 没有统一备份或恢复命令 | 每轮写入有 manifest、文件备份和 hash 状态；支持按批次恢复 | 本项目补齐 |
| 初始化/更新 | `init`、shell 专用 `sync`、`check`；更新主要由长提示词编排 | `plan/init/update/sync/themes/check/backups/restore` | 本项目命令面更完整 |
| 软件安装 | 大型 Brewfile，包含云/Kubernetes/IaC、移动端、DNS、MAS Xcode | 面向本机常用开发、编辑器、终端和 AI 工具的精简默认集 | 不照搬与当前用途无关的软件 |
| 运行时 | mise 使用 Node/Go/Rust/uv 的 `latest` | Node/Python/Deno/pnpm 和 npm CLI 固定版本；项目文件自动切换 | 固定版本更可复现 |
| Shell | 覆盖 `.zshenv/.zprofile/.zshrc/.zimrc`；Zim 在启动时下载 `latest` | 只给现有 `.zshrc` 增加标记区块；插件由 Homebrew 管理 | 保留用户 shell，避免动态下载 |
| Shell 体验 | Atuin、fzf、zoxide、direnv、eza、lazygit、Yazi、补全/建议/高亮 | 已补齐同类常用能力；不把 `rm` 静默改写为 trash | 采用体验，保留命令语义 |
| Shell 调试 | 自定义 hook 级 profiler | `MACOS_BOOTSTRAP_PROFILE=1` 使用 Zsh 内置 zprof | 更小、更易维护 |
| 终端与主题 | Ghostty + GitHub Light Colorblind；btop/Yazi/Bat/fzf/VS Code 联动 | iTerm2 + Ghostty + GitHub Dark Colorblind；btop/Yazi/Bat/VS Code 联动 | 已补齐并保留深色基调 |
| 编辑器 | VS Code settings 深合并；扩展交给 Settings Sync；无 Neovim | VS Code/Cursor settings、快捷键、扩展清单；Neovim 插件按 commit 固定 | 本项目覆盖更广 |
| Git | include 仓库配置；强制 1Password 签名、gh credential、`safe.directory=*` | include Home 中的复制配置；保留身份、签名、credential 和 safe.directory | 不带入机器专属和全局信任 |
| macOS | infat + duti；修改默认 shell 需要 sudo/chsh | duti 管理常见代码扩展；只改低风险 Finder defaults | 不自动改变默认 shell 或系统权限 |
| AI 自动部署 | README 直接展示很长的 Consumer 提示词 | README 直接展示并同步保存独立提示词，覆盖首次、更新、同步、检查和恢复 | 已采用并收紧安全边界 |
| AI 工具配置 | `CLAUDE.md` 主要约束本仓库；无 `.claude/skills`、Codex/Cursor 规则或 MCP 模板 | Claude/Codex/Cursor 全局规则、三处 skills、CodeGraph MCP 与可选 MCP | 本项目补齐宣传与实现的差距 |
| 秘密 | 创建并在每个交互 shell source `~/.zsh_secrets` | 不创建密钥模板，不读取或复制任何秘密 | 减少泄露面 |
| 外置存储 | 可把语言缓存和工作目录统一迁移到指定卷 | 保持各工具标准 Home 路径 | 暂不引入单机特有存储拓扑 |

## 本轮采用的改进

- README 直接展示完整 AI 部署提示词，且覆盖首次部署、重配、更新、仅同步、检查和
  恢复场景。
- 新增配置专用 `deploy.sh sync`，不用为了改一个主题或别名重新运行软件安装。
- 新增 Ghostty 安全配置；剪贴板读取保持 `ask`，不使用参考项目的无提示 `allow`。
- 为已安装的 Atuin、Bat、btop、ripgrep、Yazi 增加真正会生效的配置。
- 增加 eza、lazygit、direnv、macos-trash、watch 和 Homebrew 管理的 Zsh
  completions/autosuggestions/syntax-highlighting。
- 统一 iTerm2、Ghostty、btop、Yazi、Bat 和 VS Code 的深色色盲友好配色。
- 扩大 VS Code 文件关联范围，但继续避开 html、svg、http/https 等容易劫持浏览器
  行为的类型。
- 备份 manifest 现在同时保存部署 hash 状态；恢复后再次更新不会把旧的受管文件
  误判成本机修改。

## 明确不采用的部分

- 不覆盖整个 `.zshrc`、`.zprofile`、`.zshenv` 或 mise 全局配置。
- 不在 shell 启动时从 `releases/latest` 下载并执行 Zim。
- 不运行 Claude、Codex、Grok 等供应商的动态 `curl | sh` 安装器。
- 不设置 `safe.directory = *`，不强制 1Password 签名程序和 GitHub credential
  helper。
- 不把空白 Token 模板变成每个交互 shell 自动读取的秘密文件。
- 不允许终端程序无提示读取系统剪贴板。
- 不默认安装大量 Kubernetes、云平台、IaC、移动端、DNS 服务和 Mac App Store
  软件；这些应按真实用途放入单独、可审阅的 profile。
- 不自动修改 `/etc/shells`、调用 `chsh` 或申请 sudo。

## 安全结论

参考项目的结构清楚，Consumer/Maintainer 角色划分和“禁止 Brew cleanup”规则值得
保留；主要风险来自覆盖式部署、动态远程安装、可变 `latest`、过宽 Git 信任和
剪贴板权限。本项目采用其工作流思想，但对这些风险保持更严格的默认值。
