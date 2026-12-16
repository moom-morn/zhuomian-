# 小橘 · Tauri 2 + Vue 3

Mac 版双击根目录的 `小橘.app`。Windows x64 版请完整解压，保留 `WebView2Loader.dll` 和 `mochi.exe` 在同一目录，双击 `mochi.exe`。需安装 Microsoft Edge WebView2 Runtime。两端均内置私人照片，请勿公开分发。

右键桌宠或点击系统托盘打开菜单。可切换模板、睡觉、打开鼠标穿透、预览动作或回到右下角。「宠物大小」支持 50%、75%、100%（默认）、125%、150%、200%、300%、400% 和 500%。三个模板共用并记住选择。调节时若空间不足，会按屏幕可用区域等比缩小。打开鼠标穿透后，从托盘关闭。首次使用默认显示「迎面走来」，后续在本机记住模板。长按拖动，轻点显示爱心。

右键桌宠或打开托盘菜单，进入「迎面走来设置」，选择「道路靠左」「道路中间」或「道路靠右」调整人物站位。取消勾选「显示道路」可隐藏背景，人物大小和站位保持不变。默认显示道路、人物居中，两项设置会自动保存在本机，仅对「迎面走来」生效。

## 桌面事件

CPU 持续 5 秒达到 85% 会提示，低于 70% 恢复。持续工作一小时后提醒，空闲五分钟重置。打字仅在支持的开发工具中判断，Windows 通过近期输入和鼠标位置估算，可能误触发。休眠期间不显示通知。

Mac 沿用原有 zsh 和 Codex 通知。`integrations.py` 仅适用于原机的通知配置。Windows 的构建和提交需要在 PowerShell 中加载附带脚本，再用以下命令替代普通构建和提交命令。路径请改成实际解压位置。

```powershell
. 'C:\Mochi\mochi.ps1'
Invoke-MochiBuild npm run build
Invoke-MochiCommit -m 'update'
Send-MochiEvent codex
```

最后一条用于测试本轮完成提醒。Windows 可把 `codex-notify.ps1` 接到自己的完成回调中。脚本不读取消息内容，不会自动改动用户已有的通知或终端配置。

## 开发

源码使用 Node 22.12+、Rust stable、对应平台的原生构建工具。Windows 原生构建使用 MSVC 和 Windows SDK。在这台 Mac 的项目目录先运行 `source .local/env` 加载项目私有 Rust 工具链。使用系统 Rust 时跳过这一步。

```sh
npm ci
npm start
npm run build
npm run package -- --bundles app  # 在 macOS 上
npm run package -- --bundles nsis # 在 Windows 上
```

Vue 入口是 `src/App.vue`，事件队列在 `src/useActivity.ts`。Rust 后端在 `src-tauri/src`。`public/pets` 内含三套模板的预渲染素材，替换原始 JPG 不会自动更新它们。`legacy-swift` 保留旧版和原始绘制代码，运行新版不需要它。避免同时运行新旧版本。

## 发布包与素材制作

[GitHub Releases](https://github.com/moom-morn/zhuomian-/releases) 中的 `Mochi-Walk-*` 包含「迎面走来」等三个模板，`Mochi-Windows-*` 和 `Mochi-macOS-*` 为旧版双模板包。

以下命令在仓库根目录执行，使用 Python 3 和 Pillow（验证版本 11.3.0，需支持动画 WebP）。脚本会覆盖对应素材，建议在干净的工作副本中运行。普通应用构建不需要执行这些步骤。

```sh
python3 -m pip install Pillow==11.3.0
# 从 .local/walk/body.png 生成走路动画、静止图和预览
python3 scripts/assets/make.py
# 从仓库已有的 .local/frames 帧导出猫咪和照片模板
python3 scripts/assets/export.py
# 生成历史合成图。使用仓库中的裁剪 JPEG，脸部像素可能与历史结果略有不同
python3 scripts/assets/compose.py
```

如需重新绘制猫咪和照片模板的 880 张原始帧，在 macOS 上安装 Swift 命令行工具后执行以下命令。

```sh
swiftc -import-objc-header legacy-swift/Notifications.h \
  legacy-swift/Activity.swift legacy-swift/Cat.swift scripts/assets/main.swift \
  -o .local/render-frames
.local/render-frames
python3 scripts/assets/export.py
```
