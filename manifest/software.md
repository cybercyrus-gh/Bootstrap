# 当前机器的软件迁移清单

这份清单记录项目生成时机器上的 Homebrew 顶层软件和 Node 全局 CLI，防止“一键
配置”在不提示的情况下缩小范围。

## 默认自动管理

| 类别 | 软件 |
| --- | --- |
| Homebrew 基础 | awscli、gh、mise、uv、tmux、yt-dlp、pngquant |
| 终端效率 | atuin、bat、btop、direnv、eza、fd、fzf、git-delta、jq、lazygit、macos-trash、ripgrep、shellcheck、starship、tree、watch、yazi、yq、zoxide、Zsh completions/autosuggestions/syntax-highlighting |
| 编辑器与系统 | Git、Neovim、duti、VS Code、Cursor、iTerm2、Ghostty、JetBrains Mono Nerd Font |
| AI CLI | Codex CLI |
| mise 运行时 | Node.js、Python、pnpm |
| mise npm backend | codegraph、agently-cli、Chrome DevTools MCP 1.6.0 |
| mise Node + npm | mcporter 0.12.3（私有 npm prefix + 固定 Node wrapper） |
| mise Python + uv tool | Scrapling 0.4.11、Headroom 0.32.1 |
| Agent 兼容桥接 | `~/.local/bin/npx` 经 mise Node 24.14.0 启动插件型 MCP |

Homebrew 的间接依赖由公式解析，不在这里逐项固定。

## 保留但不自动安装

| 软件 | 当前来源 | 原因 |
| --- | --- | --- |
| Claude Code / Desktop | Anthropic 官方发行渠道 | 默认不安装；如果用户自行安装，MCP 注册脚本只会接入检测到的客户端。 |
| CodexBar | `steipete/tap` cask | 当前是第三方 tap；在新机器上应先单独审阅和信任来源，再决定是否安装。 |
| JCode | `1jehuang/jcode` tap | 第三方 tap，仅通过 `--with-jcode` 明确安装。 |
| Graphify | PyPI `graphifyy[mcp]` | 固定为 0.9.25，仅通过 `--with-graphify` 安装。 |
| Desktop Commander | npm MCP 0.2.46 | 权限覆盖文件系统和命令执行，仅通过 `--with-desktop-commander` 明确安装。 |

项目不会为了匹配这份清单而卸载任何额外软件。需要加入新的可信软件时，更新
`Brewfile` 或 `config/mise.toml` 并审阅实际 diff。
