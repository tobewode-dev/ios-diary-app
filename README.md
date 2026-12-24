# 微光日记 · Lumina Diary
一款为 iOS 17+ 打造的原生 SwiftUI 日记应用。采用本地 JSON 持久化、系统照片选择器、人脸/设备认证保护、日历/时间线、收藏、标签、搜索、情绪统计、草稿和导出。无需账户或服务器。

## 构建
安装 Xcode 和 XcodeGen，运行 `xcodegen generate` 后用 Xcode 打开项目。GitHub Actions 在 `lumina-diary-v1` 分支生成未签名 IPA。安装到真机需自行使用合法开发签名。

## 隐私
日记数据仅存于应用沙盒，启用系统文件保护；可选系统设备认证遮罩。JSON 导出包含日记文字和照片，须妥善保存。删除条目前会确认。本项目不上传日记数据。
