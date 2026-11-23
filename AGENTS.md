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
## 完成标准

每个里程碑结束前必须运行 tools/check.ps1 并全部 PASS。涉及画面的改动还要执行截图脚本，对照 docs/style.md 自检。自动检查只覆盖语法与启动，移动、碰撞、互动、切场和触屏仍需对应里程碑实测。

## 汇报格式

每次完成后固定汇报做了什么、如何验证（附 check.ps1 结果）、与设计文档的差距、未完成项、风险。

## 禁区

不新增未经批准的依赖。不修改玩法数据结构而不更新 docs/design.md。API Key 不得进入客户端或仓库。

## 经验记录与计划

每次遇到环境或工具问题，把原因和解决办法追加到下面的已知问题。复杂任务先给方案并等用户确认，再改代码。

## 已知问题

- PowerShell 5.1 按系统编码读取无 BOM 的脚本，中文可能导致解析失败。工具脚本统一保存为 UTF-8 BOM。
- PowerShell 5.1 的 Start-Process 退出码可能丢失。等待退出前保留进程句柄，并检查标准输出和错误输出。
- Godot 编辑器会读取用户的 Android 配置。check.ps1 使用 build/ 下的独立用户配置，只需 Godot，避免依赖 Android SDK/JDK。
- 受限会话可能拒绝 Godot 写入用户目录或读取证书库。这类错误会使检查失败，需要在具备正常本机权限的终端运行。

- Android 导出需要开启 rendering/textures/vram_compression/import_etc2_astc 并指定应用图标。缺图标时 Godot 可能退出码为 0 仍输出 ERROR，需同时检查日志。
- Redmi 首次运行出现 CopyShaderGLES3 链接错误，随后两次冷启动未复现，尚未确认根因。系统组件也会在应用 PID 下写 Error 日志；部署完整显示日志，引擎错误或 Fatal 失败，其余标 WARN，人工复核。

- Godot 4.7.2 已有原生 VirtualJoystick 类，项目摇杆使用 HuiJoystick 避免重名。
- 仅导出所选场景时，数据辅助脚本在真机 APK 中曾缺失。导出预设使用明确的游戏资源清单，新增运行时资源必须同步清单，并实际验证 APK 数据加载。
- M1 性能采样使用 Time.get_ticks_usec 的真实帧间隔；无头固定帧测试只能验证行为，不能作为真机帧率证据。

- 本机 SDK 的 API 37 平台目录实际名为 android-37.0。编译临时真机输入测试工具时应先确认 android.jar 的实际位置。
- 后台恢复首个帧率窗口可能含恢复绘制延迟，需要单独记录，持续前台移动采样不能混入后台切换时段。

- Godot 的 --check-only --script 入口不建立 Autoload 上下文，直接使用单例的合法脚本可能误报。check.ps1 先导入工程，再在 SceneTree 启动后逐个加载脚本，并核对解析日志。
- JSON 数值读回为浮点数。WorldState 校验后统一整数与数值类型，存档开启 full_precision，确保快照往返一致。
- 独立 SceneTree 测试会提前编译类型依赖。可复用的 Player 通过运行时节点引用取得 WorldState，避免 Autoload 安装时机影响类编译。

- 真机被同时使用或方向变化时，固定坐标自动化可能失效。核对应用前台与输入方向，按实际存档幕数确认切换结果；本次协调短暂独占后完成验证，并恢复原旋转设置。

- Android 启动 Activity 不应猜测 GodotApp；该内部类未对外导出。使用 cmd package resolve-activity --brief 查询实际启动器，本项目返回 GodotAppLauncher。
- 生成的四向图集不一定等高分格。母狐使用显式 AtlasTexture 区域，避免相邻姿态的脚部残影进入侧视图。

- JSON幕数数组读回为浮点数，不能用整数常量数组的严格相等比较代替数值校验。先验证数值与整数性，再在渲染端归一化为int。
- NPC点位除物理间距外必须检查实际树冠遮挡和气泡可见性；Windows截图不能代替真机连玩与性能证据。

- PowerShell的单路点数组会被展开成两个标量。临时触屏测试使用一元逗号保留二维结构，并在每次分支后直接断言实际存档，不能把截图命令成功当作流程成功。

- 原生Android多指注入须先发MOVE更新已捕获摇杆，再添加第三指；只在POINTER_DOWN中改变坐标不等同于拖动。触屏验收应比较实际位置，不能只看按钮按压。

- 短交互窗口截图不能忽略多次adb调用本身的耗时。将点击、等待与截图串在同一设备shell中，并核对实际按钮文案和存档；截图命令成功不等于已捕获或截到了目标动作。

- screencap本身也可能消耗扑击窗口：窗口截图与成功扑击用两次独立尝试，成功尝试中不要在点击前插入截图。冷启动2秒可能仍在引擎启动页，应等待HUI_READY及实际场景再验收恢复。

- git push返回session_id表示尚未结束，应等退出结果再做下一次推送。本轮首次推送未结束就再次推送引发ref锁冲突；最终核对远端head与本地一致解决，不使用强推。

- Windows上的Python默认文本编码可能为GBK，读取含中文的项目文件时必须显式指定UTF-8（有BOM时用utf-8-sig），写入也明确编码。只修编码后重试，不把解码错误当作文件损坏。

## Godot Creator 开发环境

当前 Agent 使用 Windows 本机 DSH 0.2.2-rc.5 原生文件工具、PowerShell 和 Godot 4.7.2 CLI。会话工作目录必须是本仓库，预设为 godot-creator，显示名 godot creator。
开始任务先读 docs/design.md、docs/style.md、docs/DESIGN_SYSTEM.md、docs/PROGRESS.md 和 docs/agent-context.md。
工具入口为 tools/hui-agent.ps1，支持 Check、Run、Verify、Capture。Capture 输出 build/agent-smoke.png，必须用图像工具检查实际画面。
独立验收场景为 scenes/agent_smoke.tscn。修改场景时同时检查节点、owner、资源路径、碰撞层和信号连接，保存后回读并由引擎导入。
功能开发必须使用独立分支。推送和 PR 按用户任务授权执行，main 合并须用户明确确认。模型凭据仅在 DSH 官方本机设置中填写。

## 素材工作流（Asset Studio）

素材统一经 HUI Asset Studio 管理，规范见 docs/ASSET_GUIDELINES.md（视觉）、docs/ASSET_PIPELINE.md（流程）、docs/ASSET_LICENSE_POLICY.md（授权），目录索引为 docs/ASSET_CATALOG.json。

开发涉及素材时按顺序执行：
1. 先检索。	ools/asset_lookup.ps1 -Query <关键词>，可按编号、名称、标签、类目、状态过滤目录。
2. 不重复生成。命中可复用素材就直接引用，不为同一用途重复出图。
3. 缺失即提需求。在 docs/ASSET_CATALOG.json 的 requests 增加条目（世界、类目、用途、规格、优先级），不要先斩后奏。
4. 按规范生产。AI 生成或合法获取，提示词与来源必须留档；同一世界内不得混用互相冲突的媒介。
5. 双审。视觉审核对照世界 style profile 与既有画面；版权审核对照证据矩阵。无法确认授权的素材不得标记 approved。
6. 建档。登记编号、名称、类目、标签、来源类型、路径、格式与尺寸、工具或链接、提示词、许可证、商用状态、修改记录、版本、状态、使用它的场景。
7. 导入。成品放入 assets/资产/<类目>/；需要进 APK 时同步 export_presets.cfg 的 export_files。
8. 验收。运行 tools/check.ps1 并跑对应场景，读取实际截图确认；只看日志不读图的"通过"无效。

硬性约束：
- 既有 assets/fox、assets/squirrel、assets/hare 与 assets/icon.png 是运行时历史路径，不移动、不改名、不覆盖。
- asset_studio/ 是工作台，不得放入运行时资源（已用 .gdignore 隔离）。
- 不编造素材来源与授权；未核实的素材只能停在 review。
- 素材工作不得改动 data/facts.json 的文案与 verified 状态。
- 素材审核不能代替手感、碰撞、触屏与性能验收。