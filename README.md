<p align="center">
  <img src="./assets/readme/hero.svg" width="100%" alt="clean-clash：macOS Clash Verge 代理、TUN 路由与 DNS 残留清理工具">
</p>

# clean-clash

退出 Clash Verge 后仍无法直连，或需要排查与公司 VPN 的网络冲突？这个 macOS Bash 工具集中处理系统代理、TUN 路由、DNS 缓存和 Clash Verge 后台服务，提供可双击运行的中文入口。

**macOS · Bash · 管理员权限**　[快速使用](#快速使用) · [清理范围](#清理范围) · [恢复服务](#恢复服务)

## 清理范围

脚本按以下顺序执行；这是代码中的实际流程，并非网络修复成功的保证。

| 步骤 | 执行内容 |
| --- | --- |
| 01 · DNS | 名为 `Wi-Fi` 的网络服务设置为 `223.5.5.5`、`114.114.114.114`；其他启用的网络服务清空手动 DNS |
| 02 · 系统代理 | 关闭启用的网络服务上的 HTTP、HTTPS、SOCKS 和 PAC 自动代理 |
| 03 · 应用 | 请求退出 Clash Verge |
| 04 · 后台服务 | 发现对应 LaunchDaemon 配置时，卸载并禁用 `clash-verge-service`，必要时强制结束进程 |
| 05 · 内核与路由 | 结束 `verge-mihomo`，尝试删除脚本列出的 TUN 路由，包括 `198.18.0.0/16` |
| 06 · DNS 缓存 | 刷新系统 DNS 缓存 |
| 07 · 验证 | 检查进程、`198.18` 路由、默认路由、公网 ping 和百度 HTTP 状态 |
| 08 · 结果 | 输出清理提示与恢复服务的方法 |

> **运行前请了解：**脚本会修改网络配置、结束进程并持久禁用 Clash Verge 后台服务，期间网络可能中断。它不会备份原有 DNS、代理或路由；使用自定义 DNS、其他代理或 VPN 时，请先记录相关配置。需要保留这些设置时，请先阅读 [主脚本](./clash-cleanup.sh)。

## 快速使用

克隆仓库后，将两个脚本保留在同一文件夹：

```bash
git clone https://github.com/robotbird/clean-clash.git
cd clean-clash
chmod +x 清理Clash代理.command clash-cleanup.sh
```

在 Finder 中双击 **`清理Clash代理.command`**，按终端提示输入 macOS 管理员密码（输入时不显示字符），等待执行结束后按回车关闭窗口。双击入口优先使用同目录主脚本；未找到时回退到 `~/scripts/clash-cleanup.sh`。

也可以直接在终端运行：

```bash
sudo bash ./clash-cleanup.sh
```

如果希望把入口放到桌面，请把 **两个文件一起复制**到桌面，或为仓库里的 `.command` 文件创建替身。只复制入口时，需要确保 `~/scripts/clash-cleanup.sh` 已存在。

## 查看清理结果

运行日志会显示 `[ OK ]`、`[WARN]`、`[FAIL]`。请检查第 7 步的各项结果；脚本没有汇总所有命令的失败，**退出码为 0 不代表全部操作成功**。最终提示主要依据 `verge-mihomo` 进程和 `198.18` 路由检查。

若仍有进程或路由残留，可按日志提示重启后再检查。公网 ping 与百度访问结果只反映对应目标的连通性，不能证明所有网络或 VPN 均已恢复。

## 恢复服务

清理后，Clash Verge 的 TUN 模式可能暂时不可用。需要重新使用时，可在 Clash Verge 设置中重新安装服务，或执行下面的命令后重启电脑：

```bash
sudo launchctl enable system/io.github.clash-verge-rev.clash-verge-rev.service
```

此命令只恢复服务的启用状态，不会恢复先前的 DNS、代理和路由。需要时请根据运行前记录的配置手动还原。

## 文件与适用范围

```text
clean-clash/
├── 清理Clash代理.command   # 双击入口，使用 sudo 调用主脚本
├── clash-cleanup.sh        # 八步清理与状态检查
├── assets/readme/hero.svg  # README 首图
├── README.md
└── LICENSE
```

面向使用 Clash Verge / Clash Verge Rev 的 macOS 环境，依赖系统自带的 `networksetup`、`launchctl`、`route` 等命令。服务标识和进程匹配写在脚本中，其他 Clash 客户端或不同版本可能需要调整；本仓库不声明已覆盖所有 macOS / Clash 版本。

这是网络残留清理工具，不是应用卸载器，不负责删除 Clash 的应用、订阅或配置文件，也不保证解决所有 VPN 问题。

## 许可证

[MIT License](./LICENSE) · Copyright © 2026 叶鹏
