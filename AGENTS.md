# 工作规范

先维护设计系统；水纹与书页统一。不同生命行动应不同。禁止提交密钥，AI仅服务端调用。
UI需运行截图；游戏验证移动/碰撞/互动/切场/触屏；AI验证Schema/异常/预算/降级。未执行明确标注。
维护PROGRESS与DECISIONS。独立codex/分支及PR。重大架构、产品方向、付费、账号授权、发布及不可逆操作先确认。

## Godot 项目

- 使用 Godot 4.7 标准版和 GDScript。仓库根目录是 Godot 工程入口。现有 Web 原型位于 `web/` 和 `backend/`。
- `scenes/` 放场景，`scripts/core/` 放游戏规则，`scripts/ui/` 放界面，`scripts/ai/` 放 AIService 客户端，`data/` 放世界 JSON，`assets/` 放素材，`server/` 放代理，`docs/` 放项目文档。
- 文件、节点资源 ID、变量和函数用 snake_case，GDScript 类名用 PascalCase。事件与知识 ID 要稳定。
- 每个里程碑完成后运行验收、记录风险、小步提交并汇报，等待指示再进入下一阶段。设计存在分歧时列出选项与推荐。

## 运行和导出

用 Godot 4.7 编辑器导入根目录 `project.godot`，按 F6 可运行当前场景，按 F5 运行主场景。

Android 导出前安装与引擎版本匹配的导出模板，在 Editor Settings → Export → Android 填入已确认的 Android SDK 和 Java SDK 路径。打开 Project → Export，选择 Android，勾选 Export With Debug，导出 APK 到 `dist/`。使用 SDK 自带的 adb 执行 `adb devices` 确认可用设备，再用 `adb -s <serial> install -r dist/hui-debug.apk` 安装并从启动器打开应用。检查横屏、启动画面和崩溃日志，保存实际运行截图。

[Godot 4.7 Android 导出文档](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)