# 支持矩阵（当前证据）

| 目标 | 状态 | 证据 |
|---|---|---|
| iOS 14 rootful | 计划支持，未验证 | rootful control/部署目标已配置 |
| iOS 15 rootless | 适配目标，未安装新插件验证 | Theos profile 已配置；iPhone 13 Pro 为 iOS 15.4.1 rootless |
| iOS 15 roothide | 计划支持，未验证 | roothide profile 和 arm64e control 已配置 |
| iOS 16 rootless/roothide | 计划支持，未验证 | 构建矩阵已配置 |
| iOS 17 | 参考基座有公开测试记录；本项目未验证 | EthanArbuckle/vcam-ios README |
| iOS 18 | 当前不承诺 | 需要新的 mediaserverd ABI 运行时验证 |

## 设备基线

- iPhone 13 Pro：192.168.0.107:27043；Dopamine rootless；iOS 15.4.1。
- iPhone 15 Pro Max：192.168.0.102:27043；rootless；iOS 版本待确认。

## 重要限制

`mediaserverd` 的私有类和方法会随系统版本变化。每个系统版本必须单独验证 Hook 是否命中、视频帧是否有效以及长时间运行是否稳定；不能因为包能安装就声称该版本已支持。
