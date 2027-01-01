# 测试与发布

- App.swift 管理菜单栏界面及倒计时。Power.swift 负责只读配置和临时唤醒请求。
- 执行 ./build.sh 后运行 build/check --live，前三秒可在另一终端用 pmset -g assertions 查看 LumaAwake 的三项请求。随后检查它们是否释放。该测试会暂时声明用户活跃。
- 打开应用，确认 Dock 无图标。开始计时，收起面板后再次打开，核对剩余时间。分别测试手动停止、锁屏、到期和退出。通过 pmset -g custom 对照两套配置，确认使用前后相同。
- 提交到 main 或提出拉取请求会触发构建。发布前更新 Info.plist 中的版本号和构建号，在对应提交上创建并推送 v 开头的版本标签，例如 git tag v1.0.1 && git push origin v1.0.1。
- GitHub Actions 在 macOS 上构建，随后在独立发布任务中校验磁盘映像并创建 Release。只有发布任务获得仓库内容写权限。发布后核对 DMG 和 SHA256SUMS.txt 两个附件。
