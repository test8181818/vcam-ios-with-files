# VCam 开发与验证流程

## 1. 上传源码

把源码包解压后上传到自己的 GitHub 仓库。不要上传 `work/camhook` 或任何原始闭源插件样本。

## 2. 触发构建

进入仓库的 Actions 页面，运行 `Build jailbreak packages`。矩阵会分别生成：

- `vcam-rootful`
- `vcam-rootless`
- `vcam-roothide`

下载与设备环境匹配的 artifact。

## 3. 设备安装

在设备上的包管理器中安装对应 deb。安装后重启 `mediaserverd`，必要时重启 SpringBoard。

## 4. 初始测试

先使用 `test-assets/vcam-grid.png`，再使用 `test-assets/vcam-grid.mp4`。面板默认隐藏，摇一摇打开。

验收重点：

- `mediaserverd` 中加载 `vcam`；
- SpringBoard 中加载 `vcamui`；
- 相机客户端看到测试图案；
- 切换图片/视频无需重启客户端；
- 关闭开关后恢复真实相机；
- 连续运行十分钟内存不持续增长；
- 切换前后台不导致 `mediaserverd` 重启。

## 5. 反馈资料

如果验证失败，只需要提供：设备型号、iOS 版本、越狱类型、安装的 profile、现象和 `[VCam]` 日志。不要提供密码或授权信息。
