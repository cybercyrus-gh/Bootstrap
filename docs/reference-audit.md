# 参考项目审计与取舍

本项目参考了 `stringke/dotfiles` 的“清单 + 部署脚本 + 健康检查”组织方式，但实现
是独立编写的。对参考仓库提交
`9f9796ff61ad0c501877d82ec876e491ed518d3e` 的 29 个已跟踪文件进行了完整静态审阅。

## 没有照搬的设计

- 不整体覆盖 `.zshrc`、`.zprofile`、mise 全局配置等核心文件。
- 不从 `latest` 或 `HEAD` 地址下载内容后直接交给 shell 执行。
- 不把 API Token 和云凭据导出到每一个交互式 shell。
- 不设置 `safe.directory = *`，不强制使用某台机器上的签名程序或 credential helper。
- 不允许终端程序无提示读取系统剪贴板。
- 不引入与当前机器用途无关的大量 Homebrew taps、云平台和 Kubernetes 工具。
- 更新时不能只审阅文件名；必须查看脚本与启动配置的实际 diff。

## 本项目采用的控制

- Homebrew 安装脚本固定到 Git commit，并校验仓库内审阅过的 SHA-256。
- 所有本地配置改动先备份，shell 只管理标记区块，并可恢复。
- Homebrew 只补装清单，不执行 cleanup，也不卸载现有软件。
- mise 版本明确固定，同时支持项目配置文件自动切换。
- 密钥、Git 身份、SSH、云配置以及 Codex/Claude/Agents 数据均明确排除。

这些控制不能替代对后续更新的代码审阅。任何修改 `bin/`、`config/`、`Brewfile`
或 CI 工作流的提交，都应在运行 `apply` 前检查实际差异。

