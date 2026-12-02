# 一念 iPhone 项目（构建准备版）

这是用于 GitHub Actions 在云端 macOS 上尝试编译的 Xcode 项目骨架，包含 SwiftUI 界面、CoreBluetooth 戒指监听、蓝牙用途说明和自动构建工作流。

## 当前边界
- 此项目尚未在真实 Xcode 环境中编译，也未在 iPhone 真机验证；GitHub Actions 首次运行结果才可确认是否通过编译。
- 自动构建产物是 **iOS 模拟器版 `.app`**，不是可直接安装到真实 iPhone 的签名安装包。
- 真机安装仍需要 Apple 签名与有效 provisioning profile；免费 Apple ID 的限制与付费开发者计划不同，云端编译不会绕过签名要求。
- 蓝牙协议仍按已验证的保守候选规则处理：六字节 `3C 02` 数据包取最后一个字节。超过 255、回绕、戒指复位和完整协议尚未验证。
- 不写入戒指 RX 特征，不执行 DFU/OTA。

## 自动构建
GitHub 仓库收到 `main` 分支提交后会运行 `.github/workflows/ios-build.yml`，也可以在 Actions 页面手动运行。若成功，会在该次运行的 Artifacts 中提供 `Yinian-iOS-Simulator`。
