# DECISIONS

2026-11-17：npm不可用，Canvas作为可替换玩法验证骨架；FastAPI已安装，避免新增依赖。无远程仓库；.git写权限阻止建分支。未调用付费API。


2026-11-22 M0：Godot 工程置于仓库根目录，使用 GL Compatibility 和 1280×720 的横屏基准。空白场景沿用既有米黄纸色。Android 用非 Gradle 导出预设和临时包名 org.hui.demo，覆盖 ARM64 真机与 x86_64 模拟器。导出过滤仅包含主场景及其依赖，后续引入 JSON 时需更新导出过滤并验证 APK 内的数据加载。
2026-11-22：检查使用独立 Godot 用户目录，仅依赖 Godot。配置和产物留在本机。截图辅助 GDScript 仅在 build 中生成。Android 部署暂用用户级设置备份与恢复，执行前关闭编辑器。

2026-11-22：开启 Android 必需的 ETC2/ASTC 导入，添加纸色水纹临时图标。部署前停止旧进程，日志采集失败仍报错，Godot/AndroidRuntime 错误或 Fatal 阻断部署，其他组件 Error 完整输出并提示复核。
