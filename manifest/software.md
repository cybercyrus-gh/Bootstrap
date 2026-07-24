# 当前机器的软件迁移清单

这份清单记录项目生成时机器上的 Homebrew 顶层软件和 Node 全局 CLI，防止“一键
配置”在不提示的情况下缩小范围。

## 默认自动管理

| 类别 | 软件 |
| --- | --- |
| Homebrew | awscli、gh、mise、pngquant、tmux、uv、yt-dlp |
| mise 运行时 | Node.js、Python、Deno、pnpm |
| mise npm backend | codegraph、agently-cli、mcporter |

Homebrew 的间接依赖由公式解析，不在这里逐项固定。

## 保留但不自动安装

| 软件 | 当前来源 | 原因 |
| --- | --- | --- |
| CodexBar | `steipete/tap` cask | 当前是第三方 tap；在新机器上应先单独审阅和信任来源，再决定是否安装。 |

项目不会为了匹配这份清单而卸载任何额外软件。需要加入新的可信软件时，更新
`Brewfile` 或 `config/mise.toml` 并审阅实际 diff。

