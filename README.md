# UnblockNeteaseMusic Windows GUI

![控制台界面预览](assets/gui-screenshot.png)

一个轻量的 Windows 图形启动器，用于配置和控制 [UnblockNeteaseMusic/server](https://github.com/UnblockNeteaseMusic/server)。

## 使用

1. 从项目 Releases 下载与电脑匹配的 `unblockneteasemusic-win-x64.exe`，放到本目录。该 exe 不包含在本仓库中。
2. 双击 `launch.vbs` 打开控制台。PowerShell 在后台启动，不显示命令行窗口。
3. 选择音源、代理端口和音质，点击“启动服务”。网易云音乐客户端代理填 `127.0.0.1:8080`。

Windows 10/11 自带 Windows PowerShell 5.1，无需安装 Node.js。

## 功能

- 音源勾选：酷狗、波点、咪咕、yt-dlp、QQ、酷我、JOOX、YouTube、B 站等。
- 代理监听地址、端口和可选上游代理。
- 音质设置：无损请求、跨音源选择最高码率、最低码率门槛。
- 当前用户登录 Windows 后自动在后台启动服务。
- 默认仅监听 `127.0.0.1`，不会修改系统代理或 hosts。

更高音质取决于音源是否提供相应版本。设置最低码率门槛后，如果没有音源达到门槛，该曲可能无法替换。

## 音源和参数

音源支持、凭据要求以及 `ENABLE_FLAC`、`MIN_BR`、`SELECT_MAX_BR` 等参数以 [上游项目文档](https://github.com/UnblockNeteaseMusic/server) 为准。部分音源需要 Cookie、外部工具或特定地区网络环境。

## 图标

`unm-icon.ico` 使用 GitHub 上 UnblockNeteaseMusic 组织头像，仅用于识别上游项目。该标识归其权利人所有，本 GUI 项目与上游无官方关联。

## 许可证

本仓库中的 GUI 启动器脚本以 MIT License 发布。上游服务程序由用户自行从官方 Releases 获取，并继续遵循其自身许可证。
