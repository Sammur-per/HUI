# 日常开发流程

首次使用时打开项目文件夹，在空白处右键打开终端。以下命令在项目根目录执行。不需要安装额外 PowerShell 模块。

## 首次配置

1. 复制配置模板。
   `Copy-Item tools/config.example.ps1 tools/config.local.ps1`
2. 用记事本打开 tools/config.local.ps1，在 GodotPath 的单引号内填写 Godot 4.7.2 标准版程序完整路径。推荐选择文件名带 console 的版本，能记录完整日志。
3. Android 尚未配置时，Sdk、Java 和设备序列号保持空字符串，仍可运行自动检查和 Windows 截图。
4. 配置文件仅保存在本机，不要提交。三个队员分别填写自己的路径。

## 每次改完代码

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1
```

看到最后一行 PASS 汇总：4/4 检查通过才算通过。FAIL 后先阅读具体文件和错误，再修正重跑。退出码 0 表示通过，1 表示失败。详细进程日志保存在 build/。JSON 为空时跳过。脚本先导入工程，再逐个解析 GDScript，最后以固定帧率模拟主场景 3 秒。它检查运行时错误，无法自动判断操作手感和内容是否好看。

## Windows 画面自检

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/screenshot-windows.ps1
```

工具运行主场景 3 秒，从真实渲染帧保存截图到 docs/screenshots/windows-时间.png，并自动退出。打开图片，对照 docs/style.md 检查纸色、线条、文字与控件风格。该截图包含游戏画面，不包含窗口边框。临时截图辅助脚本放在 build/，不进入游戏提交。

## Android 首次准备

安装 Android Studio 并完成 SDK 安装，在 SDK Manager 中确认 Android SDK Location，安装 Platform-Tools 和 Godot 4.7 导出文档要求的 SDK 组件。确认 Java SDK 所在目录，该目录内应有 bin/java.exe。把两条实际路径分别填到 AndroidSdkPath 和 JavaSdkPath。不要根据别人电脑的路径猜测。

在 Godot 编辑器安装与引擎完全匹配的导出模板。相关组件见 [Godot 4.7 官方说明](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)。

手机开启开发者选项和 USB 调试，使用数据线连接，在手机上允许 USB 调试。部署前关闭 Godot 编辑器，避免编辑器同时保存配置。部署脚本临时写入 Android 路径并在结束时恢复原编辑器配置。强制结束脚本会中断恢复，重新执行前请检查编辑器设置。

## 一键部署

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/deploy-android.ps1
# 多台设备时使用 adb devices 列出的序列号
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/deploy-android.ps1 -Serial '设备序列号'
```

脚本先检查配置、运行自动检查，然后导出 build/hui-debug.apk、安装、启动、等待 4 秒、保存手机截图，并显示本应用进程的 Error/Fatal 日志。多台设备也可在本机配置中填写 DeviceSerial。

设备 unauthorized 时解锁手机并允许调试，offline 时重新连接。导出失败检查匹配版本的模板、SDK 组件、JDK 和 debug 签名。安装签名冲突时先保留需要的存档，再决定如何处理旧应用。应用崩溃或无法获取进程时部署会失败，需要手动查看 Android Studio Logcat。日志按当前进程筛选，系统进程记录的崩溃可能需要另查。

## 提交和汇报

提交工具、文档和需要审查的截图。build/、config.local.ps1、密钥及 APK 均不提交。完成汇报写明做了什么、如何验证及实际检查输出、与设计文档的差距、未完成项和风险。

部署会先停止应用旧进程再启动。引擎、AndroidRuntime 错误或 Fatal 会返回失败，其他进程内组件 Error 会完整输出并标 WARN，需要人工复核。首次安装的着色器错误应保留日志，冷启动无错不能证明首次运行问题已修复。
