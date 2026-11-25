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

看到最后一行 PASS 汇总：8/8 检查通过才算通过。FAIL 后先阅读具体文件和错误，再修正重跑。退出码 0 表示通过，1 表示失败。详细进程日志保存在 build/。JSON 为空时跳过。脚本先导入工程，再逐个解析 GDScript，最后以固定帧率模拟主场景 3 秒。它检查运行时错误，无法自动判断操作手感和内容是否好看。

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

## M1 移动回归与调参

运行下面的行为检查，它会加载主场景并验证移动、碰撞、相机边界和合成触摸事件。通过后仍需真机触屏测试。

```powershell
. ./tools/config.local.ps1
& $GodotPath --headless --path . --fixed-fps 60 --script tools/verify_m1.gd --quit-after 2500
```

调参只修改 data/tuning.json。move_speed 是每秒移动距离，radius 是摇杆半径，deadzone 是 0–1 的摇杆死区，smoothing_speed 越大相机追得越快，fox.height 是狐狸显示高度。每次改完运行 check.ps1、行为回归并重新部署。地图配置及参数单位见 docs/design.md。新增运行时脚本和图片时检查 export_presets.cfg 的资源清单，确保真机能加载。

Debug 包每 10 秒输出 HUI_PERF，通过 adb logcat 的 godot 标签查看。采样采用真实时钟帧间隔，报告平均 FPS、P95/最大帧间隔、移动距离和碰撞帧数。连续用摇杆探索至少 5 分钟，覆盖树群、水岸、地图边缘，静止采样与移动采样应分别说明。Godot 无头固定帧运行的输出不能用作手机性能结果。

## M2 状态、时间与存档验证

check.ps1 增加 events.json 格式、状态存读档、坏档回退、非法事件拒绝、写入失败保护与场景接线测试。M2 阶段为 5/5，当前 M3 应看到 6/6 PASS。GDScript 在加载 Autoload 的工程上下文内逐个解析。检查过程使用 build 下的独立用户配置，M2 测试另有独立存档目录，不读取或覆盖玩家存档。

单独运行测试可以用以下命令。

```powershell
. ./tools/config.local.ps1
& $GodotPath --headless --path . --script tools/verify_m2.gd
& $GodotPath --headless --path . --fixed-fps 60 --script tools/verify_m2_scene.gd --quit-after 1000
```

预期最后分别输出 M2_TEST PASS assertions=104 与 M2_SCENE PASS assertions=10。测试会故意制造坏档和非法事件，因此对应的 HUI_SAVE / HUI_EVENT WARNING 属于预期结果；ERROR 或 FAIL 都需要处理。

Debug 包顶部小按钮循环切换五幕，电脑也能使用 F1–F5。切幕后自动保存。五组色调按清晨、上午、正午、黄昏、入夜排列在 tuning.json 的 time.tints，time.transition_seconds 控制过渡时长。修改后重新检查并部署。Release 包不创建调试按钮，不响应调试快捷键。

正式存档为 user://save.json，.bak 是上一份有效备份，.tmp 是写入中的临时文件，.corrupt.* 为坏档诊断副本。SaveService.new_game 重置并保存，load_game 成功载入旧档返回 true，无档或坏档创建新游戏返回 false；save_game 返回是否成功写入；clear_save 清除主档、备份、临时档并暂停自动保存，直到再次调用 new_game、load_game 或显式 save_game。诊断副本保留，加载流程不会把它作为进度恢复。

M2 固定五幕、约 7–8 分钟，由剧情换幕推进时间。调试切幕保留其他状态与日志，不插入剧情事件。实际互动与剧情推进在后续里程碑接入。

## M3 第1幕验证与试玩

check.ps1 已包含 M3 新数据格式与引用、序章续句/心愿、存档版本1迁移到2、真实事件顺序、有限浆果、气味冷却、固定粒子上限、多指不抢占及路线碰撞检查。M3_TEST PASS assertions=50 为预期结果。仍需按 m3-verification.md 在手机完成实际流程。

Debug 包顶部按钮长按1.2秒重开新游戏，短按仍是切幕。序章点击换句，右上角跳过。靠近母狐，等她说完离开，点击加速键上方的「嗅」，沿暖色细流到浆果；靠近后点击「吃一颗浆果」。电脑使用 WASD / Shift / Space（嗅）/ E（交互）。吃第一颗后进入上午并显示第二幕待续，仍能行走。

所有相关参数在 data/tuning.json：act1 管理浆果+8、母狐与提示；text 管理文字淡入与字号；scent 管理持续6秒、冷却2秒、粒子上限48；act1_ui 的偏移以现有加速按钮中心为基准，负 x 向左、负 y 向上。嗅中心偏移(-10,-154)，直径88；交互中心偏移(-176,-154)，尺寸182×56。不要改摇杆与加速行为来迁就新增按钮。

序章每次确认一句即保存，读档继续当前句；完成或跳过后不再播放。浆果数量、母狐离场距离与剧情事件保存。旧版存档保持原来的幕数和位置，不会虚构第一幕经历；需要体验完整 M3 时长按 Debug 按钮新开一局。


## M4 第2幕与选择存档

M4原阶段为7/7，发现补充后为8/8 PASS，M4_TEST PASS assertions=100，覆盖拿走/留下、食物增量、标记、事件顺序、一次性选择、读档恢复、气味来源及范围、真实碰撞路线、version2到3迁移、失败写入重试和失焦按压取消。原有M1–M3检查继续保留。

第2幕新增参数在tuning.act2和tuning.choice；不修改既有摇杆/加速/嗅参数。选择时只暂停玩家移动，挖土和气味继续。拿走无文本反馈，仅抚土；留下使用原文气泡。确认选择当次保存，结束表现才换到第3幕占位。读档已确认的选择不会再次加食物，仍在第2幕会恢复结果表现。

存档version3保留顶层字段，act_progress新增第2幕条目。version1、2自动迁移，不补造剧情事件。Debug长按顶部按钮可新开游戏测试完整流程。HUI_PERF新增visible_scent_frames和choice_frames，分别表示实际可见气味帧和选择界面帧；仅scent_frames>0不保证当时有来源在感知范围。


## M4补充：发现知识

M4补充时check.ps1为8/8 PASS（M5起为9/9）。最初两条知识尚未核对，检查会分别显示「WARN … 未核对」，仍可通过；不要把source改成编造的出处，也不要擅自将verified改为true。只有有出处并经过人工核对才可标记verified。

成功记录smelled_berry和smelled_acorn时分别发现fox_scent和squirrel_cache。右上纸条不接收触摸、不暂停游戏，多条按顺序显示。显示参数在tuning.discovery：fade_in_seconds=0.25、hold_seconds=4、fade_out_seconds=0.6；width、font_size、margin_right和top控制布局。修改后检查并截图。

存档version4新增discovered_facts有序ID数组；version1–3补空数组，不根据已有事件回填。get_discovered_facts返回副本，get_fact(id)读取对应内容，供以后洄归手记使用。读档不会重播发现纸条，后台仅冻结当前条的计时；显示队列不入档。需要从头验证两条发现时，长按Debug按钮新开游戏。

## M5 第3幕调试

本阶段check.ps1新增第9项，全部通过显示9/9，四条「未核对」WARN允许保留。M5_TEST检查捕猎、四种分支、失败重试、旧档迁移和真实碰撞路线；无头帧率不算手机性能结果。

长按顶部Debug按钮开新游戏，再连续体验前两幕；短按切到第3幕只用于局部调试，不会补造前两幕的选择或事件。靠近野兔自动出现两个选项，移动仍有效，走远会收起尚未确认的选项。按Space嗅，洞旁松开移动后按E伏下，约3秒后按钮变「扑」，再按E捕获；窗口错过可重试，移动会取消伏下。手机使用原来的嗅与交互按钮。

参数集中data/tuning.json的act3：wait_seconds（等待）、pounce_window_seconds（扑击窗口）、vole_satiety_gain（饱腹）、guided_offset/unguided_offset（洞位差）、两组scent_radius/scent_strength、hare_alert_interval/hare_alert_seconds（警惕节奏）。位置与路径在data/acts/act3.json。调整洞位后必须重新检查水岸碰撞与树冠遮挡。版本5会自动补齐第3幕进度，不回填事件或发现。

## M6 清除事务与存档保护验收

check.ps1 现为 11 项，全部通过显示 11/11。第 k 项运行 tools/verify_clear.gd，用真实磁盘验证「清除全部数据」的事务行为，预期输出 CLEAR_TEST PASS assertions=131。

失败注入方式：在测试中打开目标文件句柄并保持不关闭，Windows 会拒绝对该文件的重命名与删除，于是暂存阶段失败。测试随后断言注入确实生效、两层数据按字节恢复、没有暂存残留。不要改成 mock 或跳过断言来让测试通过。

单独运行：

    . ./tools/config.local.ps1
    $GodotPath --headless --path . --fixed-fps 60 --script tools/verify_clear.gd --quit-after 3000

判定约定：清除成功后旅程主档、.bak、.tmp 消失，旧备份改名为 save.json.bak.preserved.<timestamp> 保留；旅程隔离副本 save.json.corrupt.<timestamp> 保留；个人档案族整体移除并写入默认档案。清除前若任一层存在更高版本，操作被拒绝且不删除任何文件。提交前中断由 user://.hui_clear_pending 标记在下次启动时恢复。

图形证据：build/pr10-clear-before.png、pr10-clear-settings.png、pr10-clear-confirm-final.png、pr10-clear-after.png，仓库内副本位于 docs/screenshots/。
## 新增一个世界（U2 起）

1. 复制占位目录：`data/worlds/permanganate/` → `data/worlds/<你的世界 id>/`（目录名必须与 meta.json 的 `id` 完全一致）。
2. 只改这个目录里的 `meta.json`：
   - 必填：`id`、`name`、`subtitle`、`tag`（动物/物质/物件）、`theme`（#RRGGBB）、`duration_minutes`（1–240）、`status`、`facts_total`、`entry_scene`
   - `status` 取值：`preparing`（占位，入口场景留空）、`playable`（必须填 `entry_scene` 且文件存在）、`soon`
   - 可选：`cover`（封面资源路径，空字符串表示用主题色 + 名字首字占位）、`legacy_ids`（旧存档用过的 id）
3. 场景文件放你自己的目录，`entry_scene` 指向它即可。
4. **不要改**任何共享文件（`data/ui_text.json`、`data/ui_theme.json`、`data/ui_features.json`、`scripts/ui/*`）。
5. 跑 `tools/check.ps1`：第 m) 步会校验必填字段、id 与目录名一致、入口场景存在、id 不重复。
6. 货架自动出现你的世界，无需任何人改代码；从 `preparing` 调到 `playable` 只需改你目录里的一个字段。
世界的玩家可见名称按最新约定采用直观的“量词＋对象”，如“一只狐狸”“一粒高锰酸钾”；不要恢复成文学式主标题。目录ID与旧存档映射保持稳定。tag使用品牌类别（动物篇/物质篇/植物篇/物件篇/自然篇/宇宙篇/人文篇），万物搜索按这些本地元数据生成筛选结果。
