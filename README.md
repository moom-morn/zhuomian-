# 小橘 · Tauri 2 + Vue 3

Mac 版双击根目录的 `小橘.app`。Windows x64 版请完整解压，保留 `WebView2Loader.dll` 和 `mochi.exe` 在同一目录，双击 `mochi.exe`。需安装 Microsoft Edge WebView2 Runtime。两端均内置私人照片，请勿公开分发。

右键桌宠或点击系统托盘打开菜单。可切换模板、睡觉、打开鼠标穿透、预览动作或回到右下角。打开鼠标穿透后，从托盘关闭。首次使用默认显示「迎面走来」，后续在本机记住模板。长按拖动，轻点显示爱心。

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
