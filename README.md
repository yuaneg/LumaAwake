<img src="docs/icon.png" width="100" alt="临时常亮应用图标">

# 临时常亮 · LumaAwake

一个只在 macOS 菜单栏显示的 SwiftUI 工具。需要时让电脑和屏幕保持唤醒，也可以单独检查本机电源设置。

**[下载最新版 macOS 应用（ZIP）](https://github.com/yuaneg/LumaAwake/releases/latest/download/LumaAwake-macOS.zip)** · [最新 Release](https://github.com/yuaneg/LumaAwake/releases/latest) · [SHA-256 校验文件](https://github.com/yuaneg/LumaAwake/releases/latest/download/SHA256SUMS.txt)

## 界面预览

| 常亮计时 | 电源检查 |
| :---: | :---: |
| <img src="docs/timer.png" alt="选择常亮时长，示例为 1 小时" width="320"> | <img src="docs/power.png" alt="电池供电时的当前策略与本机默认值对比" width="320"> |

## 安装与使用

**找不到菜单栏太阳？** 应用运行时按 **Control + Option + Command + L** 在鼠标所在屏幕呼出或收起面板，也可以再次打开「临时常亮.app」。按 Esc 或点击面板外部收起，计时继续。快捷键被占用时请用再次打开的方式。


1. 从 [Releases](https://github.com/yuaneg/LumaAwake/releases/latest) 下载 LumaAwake-macOS.zip，解压后打开「临时常亮」。支持 macOS 13 或更高版本，包含 Apple 芯片及 Intel 架构。
2. 点击菜单栏的太阳，选择 15 分钟、30 分钟、1、2、4、8 小时或「永久」，点击「开始常亮」。收起面板后计时继续。
3. 点击「停止常亮」释放请求并保留菜单栏图标。右上角电源按钮可完全退出。卸载时退出并移除应用即可。

应用使用本地临时签名，未经 Apple 公证。下载的应用可能被系统拦截。如需自行验证，可检查源码并按下方步骤本地构建。下载目录内可用 `shasum -a 256 -c SHA256SUMS.txt` 核对压缩包。

**永久模式**没有倒计时上限。手动停止、退出应用、收到锁屏或系统休眠通知后结束。重启后不会自动开启，也不会修改系统设置。离开电脑时请主动锁屏。

## 查看电源策略

点击「电源检查」，选择电池或接电，点击刷新重新读取。绿点表示与本机默认值一致，橙点表示有差异，灰点表示系统未提供完整数据。不同的值也可能是你的个人偏好。

可查看熄屏、系统与磁盘休眠、待机、休眠文件、开盖与网络唤醒、后台任务及电源模式等项目。数据来自 IOKit 的当前和默认电源配置。读取依赖未公开接口，系统升级后可能缺失。此页只显示策略，无法据此判断当前有哪些进程阻止休眠。需要时可在终端运行 `pmset -g assertions`。

## 隐私与限制

无网络请求、无自启动项，不改写电源和锁屏设置。计时期间申请临时电源断言，每 30 秒报告一次用户活跃状态，可能延后自动锁屏。离开时请主动锁屏。收到锁屏或系统将睡眠的通知时结束计时。强制锁屏、低电量保护和合盖仍由 macOS 控制。计时结束只释放本应用的请求，电脑按系统策略继续运行。

## 开发

在安装了 Xcode 或 Command Line Tools 的 Mac 上运行：

```sh
./build.sh
open build/临时常亮.app
```

脚本执行策略对比测试、编译双架构应用、校验签名并生成 ZIP 和 SHA-256 校验文件。详见 [测试与发布](DEVELOPMENT.md)。
