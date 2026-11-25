# PROGRESS

已实现书页首页、马克笔滚动、边界/工作台碰撞、两个互动对象、留痕选择、本地记录与Mock世界API。未实现四阶段、在线AI、引擎迁移。未验证浏览器视觉、触屏、场景切换。Git提交与PR因.git权限及无remote未完成。

2026-11-17 GitHub授权已验证（私有仓库Sammur-per/HUI，具有push权限）。主分支仅初始化.gitignore，项目文件通过codex/hui-initialization分支提交待审查。API测试2项、物理断言3项与JS语法检查重新通过。浏览器视觉和触屏仍未验证。本地.git写权限与Git凭据未解决；使用连接器提交。

试玩版已通过Sites部署：https://hui-living-journal.airymagnolia8.chatgpt.site 。仅所有者可访问。静态副本位于sites/hui-play；使用world.json替代API，不包含在线AI。部署成功、静态JS语法与两个对象配置检查通过；浏览器视觉与触屏尚未实测。GitHub PR暂未同步此次静态发布适配。

2026-11-17：完成产品质量代码审查与升级提案，见QUALITY_REVIEW_V2.md。浏览器审查连接超时，未取得截图；没有修改游戏代码或部署新版本。

2026-11-17 V2：重建首页、生命书架、愿望、四章旅程、见闻、行囊和回望。内置图像生成主视觉已落地。浏览器实测桌面与390×844首页、移动靠近、一次知识互动、愿望保存与重载。流程测试四章8互动5发现及完成存档通过；未实际完整触屏通关，场内角色道具仍为程序绘制，AI未接入。发布使用BrewPage同链接更新；此轮代码尚未同步GitHub。

新增猫与叶子世界：各四章八互动，独立存档与结尾；猫快跑、叶随风漂移。三个世界24互动及独立存档逻辑测试通过。专属插画、手机实测、知识文献核验未完成。


2026-11-22 M0：完成规则、设计摘要、视觉规范、Godot 工程、空白主场景和 Android 导出预设。Windows 使用 Godot 4.7.2 验证主场景，实际渲染帧为 960×540 米黄底，见 [运行截图](screenshots/m0-windows.png)。受限会话中出现用户目录写入和系统证书库读取报错，主场景仍完成渲染。Android SDK 和 JDK 路径待确认，对应版本的导出模板待确认，APK 导出、安装、启动与 Android 截图未执行。移动、碰撞、互动、切场、触屏和 AI 尚未实现或验证。
2026-11-22 工具链：完成独立于 Android 的 check.ps1、Windows 截图、Android 部署脚本和开发流程。PowerShell 5.1 / Godot 4.7.2 检查 4/4 PASS，无效 JSON 和 GDScript 均失败即停。Windows 截图通过并核对米黄底。Android 因 SDK/JDK 路径未确认停止，导出、安装、设备截图与日志采集未实测。

2026-11-22 M0 Android：安装官方 4.7.2.stable Android debug/release 模板并校验 CRC，生成本机 debug keystore。部署脚本成功导出、安装到 Redmi 3b170d7d、冷启动及截图，check 4/4 PASS。最终部署退出 0，保留系统组件 WARN；首次启动着色器错误随后两次冷启动未复现，根因待查。截图见 screenshots/android-20261122-121155.png。

2026-11-22 M1：完成数据驱动森林、四向绘本幼狐、摇杆/WASD、碰撞和受限平滑相机，手机横屏铺满。M1 普通移动采样 300.46 秒、平均 59.98fps。M1.1 完成独立双指加速与 Shift、平滑变速及中断清零，加速采样 340.49 秒、平均 59.99fps，最大帧间隔 38.65ms。check 4/4 PASS，移动/碰撞/相机/双指/冲刺回归通过，真机后台恢复停止移动和加速。详情见 m1-verification.md。互动、切场和 AI 尚未进入实现与验证。

2026-11-22 M1.1 布局微调：加速直径 96→120，摇杆/加速外缘边距统一为 88，横向采用两侧较大安全区避让量。check 4/4 PASS、双指回归 PASS、Redmi 部署及截图通过。中央狐狸与水岸可见，控件覆盖少量角落树冠。

2026-11-22 M2：完成五幕 WorldState、版本化 JSON 存读档、换幕/后台自动保存、白名单有序事件日志和可调色调。Android 使用 Debug 小按钮切幕。check 5/5 PASS，数据 104 项及场景 10 项断言通过，M1 回归通过。Redmi 五幕截图、后台和进程重启存档一致性验证通过。记录见 m2-verification.md；Release 包与真实断电未实测。

2026-11-22 M3 美术检查点：母狐四向候选 v1 已生成，并在 Godot 米黄纸底上运行独立预览。用户已确认，素材接入第1幕。

2026-11-22 M3：完成序章续句/心愿、母狐短对话与离场、右拇指嗅/交互、2053单位安全气味路线、3颗浆果与第2幕占位。存档version2兼容迁移。check 6/6 PASS，M3 50项、M2 104+10项断言和M1回归通过。Redmi完整流程、多指、后台/冷启动验证通过；含气味的190.16秒采样平均59.22fps，最慢帧34.03ms。四张真机截图及局限见m3-verification.md。停在M3。

2026-11-22 M4开工：PR2–5已合入main，codex/m4-act2基于b71b743。松鼠独立Godot预览PASS，用户确认；第2幕编码和验收进行中。

2026-11-22 M4：完成第2幕两分支、通用选择、气味范围、version3迁移与恢复。按用户确认调整点位，check7/7 PASS，M4 100项、M3 50项、M2 104+10项和M1回归通过。Redmi从新游戏连玩两幕、拿走/留下、多指、后台清零及中途/完成后冷启动均通过。120.10秒采样平均58.71fps，含可见气味的40.04秒窗口平均58.24fps；5张手机图与完整证据见m4-verification.md。约90秒首玩节奏尚需真人盲测。停在M4。

2026-11-22 M4发现补充：基于最新main 89741e0完成两条原文知识、被动纸条队列、version4迁移与读取接口。check8/8 PASS（两条未核对WARN），发现测试72项、既有M1–M4回归通过。Redmi实际触发两条、移动加速不受阻、旧档不回填、冷启动不重播均通过；截图与存档见discoveries-verification.md。出处仍待人工核对，未接AI/手记，停在本次补充。

2026-11-22 M5美术检查点：用户确认第3幕方案及合并PR7；PR7已合入main cfd9a18，codex/m5-creek从该提交创建。野兔四姿态候选v1完成，Godot 4.7.2独立预览PASS，截图screenshots/m5-hare-preview-v1.png；现有check8/8 PASS（两条未核对WARN）。待用户确认素材后再接入玩法；第三幕尚未实现、未做真机验收。

2026-11-22 M5编码检查点：野兔已确认；完成第三幕数据、捕猎四阶段、野兔一次性选择、近远洞位与气味、两条原文发现、version5迁移。check9/9 PASS（四条未核对WARN），M1移动/碰撞/双指加速回归PASS，Windows实际主场景六张布局截图。用户已授权当前真机时段，正在覆盖四组合与性能；M5尚未宣告验收完成。

2026-11-22 M5：第三幕完成，check9/9 PASS、M5无头222项及M1回归通过。Redmi从新游戏连玩四组合，最终食物1/1/2/2、标记与事件正确；后台重置等待、冷启动一致、水面冲刺阻挡通过。真机修正探头遮挡和本幕提示位置。有效气味/加速采样50.07秒平均58.06fps，范围57.61–58.30、最慢32.59ms，未达稳定60；证据与五类截图见m5-verification.md。约90秒盲玩节奏、Release及其他机型未验收，停在M5。

2026-11-23 M6进行中：用户确认PR #2–#8已合并，fetch后本地main与远程同为4089022，由此创建codex/m6-home。数据契约先登记；主页、个人档案、卡片与导航已接入，初轮check10/10 PASS，M1回归通过；Windows八页实际截图完成。真机流程和两页各2分钟采样待验收，尚未宣告M6完成。

2026-11-23 Agent 工具配置：Windows DSH 0.2.2-rc.5 使用独立测试 Home 和原生 godot-creator 预设。新增独立 2D 验收场景、PowerShell 入口、项目上下文。移动、碰撞、靠近提示、一次性互动、真实渲染截图通过。DSH 模型身份验证和模型实际读图仍待完成。完整检查发现既有 M5 听力文案断言落后于 facts.json，同步断言到仓库原有文案后重新验收。

2026-11-23 Agent 验收补充：check.ps1 9/9 PASS，新增场景无头与图形行为测试均 PASS，实际渲染图片已检查。四条生态事实仍沿用仓库的待核对警告。Android 触屏和模型自主开发链路待验收。

## PR #10 存档保护修复

2026-11-24 完成 P2-1、P2-2 和 Android Release 入口门禁修复。

旅程读取现在返回 valid、missing、corrupt、future 四种明确状态。主档损坏或缺失时恢复有效 .bak；坏主档先移动为 .corrupt.<timestamp>，备份保持原字节。主档、备份或临时文件带有未来版本时，禁止旧版清除、覆盖或重置旅程内存。清档与轮换保留原备份为 .bak.preserved.<timestamp>，保留副本不参与自动恢复，也不自动清理。

主页显示损坏或较新版本提示。损坏旅程重开需要确认，未来版本禁用旅程入口。清除全部数据统一经过 SaveService 保护，避免 ProfileService 绕过旅程保护删除隔离文件。

Godot 4.7.2 实际声明 display/window/handheld/orientation；现有 [display] 下 window/handheld/orientation=0 已是该有效键，0 为 Landscape。保留原配置，verify_m6.gd 新增方向设置断言。

Android 正式部署使用 tools/deploy-android.ps1 -Release，先执行 check.ps1 -Release，成功后才允许设备操作和 --export-release。默认入口继续导出 Debug。

验证结果
- check.ps1 完整检查 10/10 PASS。
- verify_m6.gd 无头 136 项断言 PASS，图形截图模式 139 项 PASS。
- 修复前合成存档实际复现：坏主档加有效备份的 peek 返回 false；version=6 的 clear_save 返回 true，主档消失。
- 修复后相同类别真实磁盘文件测试通过，包含备份原字节、坏档隔离、重开确认、未来版本主档和备份保护，以及既有新游戏、继续和清除流程。
- Release 部署入口实际退出 1，因四条知识未核对在门禁阶段阻断。没有生成正式包或执行设备安装。
- 三张实际 UI 截图经检查，修复了新增提示的换行溢出。
- data/facts.json 与核实状态保持原样；没有 Android 真机验收。

## PR #10 清除事务修复

2026-11-24 完成「清除全部数据」的事务安全修复，对应上一轮审查中 clear_all 的事务缺陷。

ProfileService.clear_all 改为返回结果字典（ok、status、restore_failed、leftover、kept）并编排两层清除。新增 scripts/core/storage_tx.gd 提供暂存式事务原语；SaveService 增 has_future_files、begin_transaction、end_transaction、mark_cleared、stage_clear、commit_clear；ProfileService 启动时先运行 StorageTx.recover 完成上次中断的清除。主页按 status 显示 clear_done、clear_failed、clear_partial、clear_future 四种新提示。

保留约定不变：旅程 .corrupt.<timestamp> 与 .bak.preserved.<timestamp> 在成功清除后仍保留在本机；个人档案族整体移除后写入默认档案。data/facts.json 与四条知识核实状态未改动。

验证结果
- check.ps1 完整检查 11/11 PASS（新增第 k 项清除事务）。
- verify_clear.gd 真实磁盘 131 项断言 PASS，覆盖正常清除、旅程层失败、档案层失败、中途回滚、未来版本拒绝、隔离副本保护、提交前中断恢复、重启后默认状态与路径守卫。
- 失败注入使用操作系统行为：占用文件句柄令重命名失败，没有 mock 文件系统；每个失败用例都断言注入确实失败，避免测试假通过。
- verify_m6.gd 图形模式 136 项断言 PASS；M6 无头与 M2–M5 既有检查全部 PASS，无回归。
- 图形模式实际截图 pr10-clear-before/settings/confirm/confirm-final/after 经检查；清除后主页回到「开始」，知识卡片 0/4，提示「已清除全部本地数据。」。
- 未完成：Android 真机未验收；主页与卡片页各 2 分钟采样未执行；.clearing 提交阶段删除失败的磁盘满场景只能由 StorageTx 单元断言覆盖，未在真机构造。
## 2026-11-24 界面 U1：外壳、路由、过渡、设计系统、五页骨架

分支 dsh/ui-shell（独立 worktree，未动共享工作树里他人的未提交改动）。

已交付
- data/ui_theme.json（颜色/字号/圆角/间距/动效令牌，含新增的浅纸、辅助墨、矿物紫、选中背景）
- data/ui_features.json（入口注册表：ready/preview/soon + 占位文案）
- scripts/core/ui_theme.gd（令牌访问 + Theme 构建 + 结构校验）
- scripts/ui/ui_router.gd（Autoload：路由栈、返回键、弹层栈、last-wins 导航；仅在新外壳 attach 后接管返回键，避免干扰旧壳）
- scripts/ui/ui_shell.gd（AppShell：NavRail + PageHost + SheetHost + Toast + HuiTransition + 性能浮层；五页预实例化）
- scripts/ui/ui_pages.gd（世界/创作/图鉴/手记/我的 五页骨架，各自视觉中心）
- scripts/ui/ui_kit.gd、ui_nav_rail.gd（矢量图标 + 滑动选中指示器）、ui_sheet.gd（底部半页 / 右侧抽屉）、ui_page.gd（页面基类，滚动位置保留、列表交错淡入）、hui_transition.gd（ENTER/RESUME/EXIT/RETURN）、ui_perf_overlay.gd
- scenes/ui_shell.tscn（新外壳入口，暂与 scenes/app.tscn 并行）
- docs/ui-design.md（页面地图、导航规则、令牌、组件、过渡规范、新增页面步骤、洄归仪式）

验证
- tools/check.ps1 11/11 PASS（旧壳仍在主场景，未回退任何既有测试）
- 新外壳 headless 无脚本错误；1280x720 实拍 docs/screenshots/ui/u1-world-1280x720.png
- 未接入主场景：待把 tools/verify_m6.gd 移植到新外壳后一次性切换，避免测试倒退。
## 2026-11-24 U1 收尾：主场景切换 + UI 测试入闸

- 主场景切到新外壳（scenes/app.tscn → ui_shell.gd）；旧壳降级为 app_legacy.tscn 仅供游戏流程回归测试。
- 新增 tools/verify_ui.gd（23 断言）与 check.ps1 第 l) 步 → **12/12 PASS**。
- 修复返回键关不掉弹层的问题（路由与面板状态不同步）。
- M6 回归仍 136 断言全过（跑在 app_legacy.tscn 上）。
## 2026-11-24 U2（第一阶段）：世界目录 + 货架数据驱动

- data/worlds/fox/meta.json（幼狐，playable，legacy_ids: autumn_forest）、data/worlds/permanganate/meta.json（占位 preparing）
- scripts/core/world_catalog.gd：扫描/校验/排序/旧 id 归一/主题色
- 世界页货架与外壳的世界详情改为读 WorldCatalog（新增世界不改代码）
- tools/verify_worlds.gd + check.ps1 第 m) 步 → 13/13 PASS
- 待办（U2 剩余）：世界详情右侧抽屉完整版、封面放大进世界过渡与线程加载串联、文案核对
## 2026-11-24 U2 完成：世界详情抽屉 + 进入世界过渡

- 世界详情右侧抽屉：封面、类型、时长、知识进度、按存档状态的开始/继续/重新开始，占位世界置灰说明
- 进入世界：封面放大 320ms → 洄纹 450ms → 线程加载就绪即切换（无同步加载）
- 修复帧数估算超时 → 改墙钟计时
- verify_ui 29 断言；check.ps1 13/13 PASS
## 2026-11-24 U3（第一阶段）：知识卡片详情

- 卡片详情改为两个标签页：**正面**（插画占位、正文、第 N 幕）/ **来源与另一种看法**（来源标题、链接、待核对角标仅调试包可见、获得时间含"旧旅程导入，时间未知"），不做翻转动画。
- 未发现的卡片只显示线索与"调试包可见线索"提示，正文不剧透（测试用动态断言比对 facts.json 的 text）。
- verify_ui 扩到 37 断言；check.ps1 仍 13/13。
- 待办（U3 剩余）：图鉴按世界分组与"已收集 x / 总数"结算口径、卡片展开保持滚动锚点、两层存档的界面侧接线（重开不清档案已由 M6 回归覆盖）。
## 2026-11-24 U3 收尾 + U4 主体

U3 收尾
- 图鉴按世界分组：每组「世界名 + 类型 Chip + 该组 x / y」，已发现显示「第 N 幕 · 已收集」，未发现显示线索与「未发现」。
- 卡片标签页（上一轮）已可切换；未发现卡片不剧透正文（测试动态比对 facts.json）。

U4 主体
- 游戏内左上角「暂停」键 + Android 返回键（UIRouter.game_active）→ 暂停半页：继续 / 回到主页（自动存档）/ 重新开始（二次确认）/ 音量 −＋。
- 我的：昵称输入（最多 8 字，保存失败回滚）+ 6 个头像（爪/叶/水/果/月/星）+ 四项统计（开始/完成/收集/累计时长）。
- 清除全部数据改为**两步确认**，第二步明确提示"不会再回来"。
- 洄归仪式壳 `scripts/ui/hui_return.gd`：水纹由外向内收拢（2.1s）→ 标题「洄归」→「你回到了自己的世界。而世界，在你眼中已不再相同。」→ 收场句「万物各有其生，而归宿皆为洄。」→ 主按钮「翻阅这段生命的手记」。**仅通过 `show_return()` 调用**，普通退出一律走 EXIT；调试包在关于页有「预览洄归仪式（调试）」入口。
- verify_ui 扩到 44 断言；check.ps1 13/13 PASS。
- 待办：手记阅读页（目前只有列表壳与空状态）、创作页的"我的创作"仍为空状态、洄归仪式的真实完成事件（当前项目没有 journey_completed 信号，等玩法给出后再接，绝不虚增完成数）。
## 2026-11-24 U4 收尾：手记阅读 + 滚动记忆修复

- 手记列表可点开**阅读抽屉**（杂志式：日期·世界 / 标题 / 正文 / 右对齐结尾话语），只读不写，测试断言不新增记录。
- 修复：外壳切换页面时直接改 visible，绕过了 `UIPage.activate()`，导致**滚动位置记忆从未生效**；现改为调用 activate，并把"记住滚动"提到隐藏之前（隐藏会折叠 ScrollContainer 把滚动归零）。
- 连点测试 60 → **100 次**；verify_ui 49 断言；check.ps1 13/13。
## 2026-11-24 U5（一）：截图证据与洄归仪式修复

- 新增 `tools/ui_capture.gd`：一次跑出 16 张验收截图（五页 + 世界抽屉 + 卡片正面/来源/未发现 + 手记阅读 + 设置 + 关于 + ComingSoon + 暂停 + 洄归仪式 + 组件总览），输出到 `docs/screenshots/ui-5/`。截图前会注入真实档案（3 张卡片、1 篇手记、进行中的旅程、12 分钟时长），避免全空状态。
- 修复 **洄归仪式根本画不出来**：隐形页面不参与布局，节点 size 恒为 (0,0)；`_layout()` 现在显式铺满屏幕并给水纹层设尺寸。
- 修复 **洄归仪式文案与水滴重叠**：水纹中心移到 0.30 屏高、文字块下移到 0.54 屏高，主按钮随后。
- 修复 **截图工具按帧等待**：本环境帧率远高于真实时间，按帧等待会拍到动画中间态（曾拍到只有水滴、没有文字的仪式）；改为墙钟等待（每"帧" 20ms）。
- 视觉自检：世界页/图鉴/洄归仪式逐张看过；图鉴分组与 3/4 计数正常，未发现卡片只显示线索。
- 待办：真机部署 + 帧率采样（含旧壳基线）、组件总览图复核、最终验收报告。
## 2026-11-24 U5（二）：过渡计时与帧间隔实测（桌面 1280x720 windowed）

用 `tools/ui_perf.gd` 量了四项（同一台机器、同一构建）：

| 项 | 实测 | 目标 | 帧间隔 p95 / 最慢帧 |
| --- | --- | --- | --- |
| 导航页切换 | **181 ms** | 220 ms | 7.57 ms / 11.85 ms |
| 半页（抽屉）弹出 | **284 ms** | 280 ms | 7.59 ms / 21.84 ms |
| 进入世界（封面+洄纹+加载） | **975 ms** | 770 ms | 8.03 ms / 203.40 ms |
| 连点 100 次 | 128 ms 总 | — | 2.43 ms / 3.36 ms，最终停在最后一次请求页 |

结论
- 导航与半页都在指标内（p95 < 20ms、最慢帧 < 50ms）。
- 进入世界比预算多约 200ms，且伴随**一个 203ms 长帧**；`instantiate_ms` 只有 0.4ms，说明长帧来自森林场景入树时整棵节点树的 `_ready`（摇杆、按钮、导演等），不是实例化本身。
- 该长帧发生在封面/洄纹仍遮盖画面期间，桌面截图中未见可见卡顿；**必须在真机上确认**。
- 连点 100 次无泄漏、无错乱、稳定停在最后请求页。

顺带修了测量本身的两个坑：半页 `is_open()` 在动画开始时即为真（改用"位置连续 3 帧不变"计时）；进入世界在封面放大阶段洄纹尚未激活（改为先等激活再等结束）。
## 2026-11-24 U5（三）：真机验收通过（Redmi Note 13 Pro / Android 16）

安装：`adb install --no-incremental -r -t`，系统弹出「USB 安装提示」10 秒倒计时，需点「继续安装」；未点则返回 `INSTALL_FAILED_USER_RESTRICTED`。**未改任何系统设置**。

启动横幅
```
HUI_UI_BOOT viewport=(1600.0, 720.0) screen=(2712, 1220) renderer=Adreno (TM) 710 debug=true
```

静置 45 秒（世界页，600 帧/窗口）
```
HUI_UI_PERF page=world fps=60.00 p95_ms=16.67 max_ms=16.67 frames=600   ×7 次
电池温度 27.2°C
```
→ 帧间隔锁在 vsync 16.67ms，p95 与最慢帧相等，无掉帧。

对照：设备上"当前界面"（他人构建 org.hui.demo）基线为 fps 60.0 / p95 17.2–17.4 ms / max 18.4–30.3 ms —— 新壳的帧间隔更稳。

其他真机结果
- **切后台再回来**：HOME → 4 秒 → 重新进入，进程号不变（9073），回到离开时的页面（我的），无重启、无白屏。
- **连点 20 次导航**：进程号不变，无崩溃、无错乱。
- 五页真机截图已出（世界/创作/图鉴/手记/我的），位于构建目录 dist/。

发现的真机问题（待你决定）
1. **逻辑视口 1600×720**：20:9 手机上被 expand 拉伸到 1600 宽，界面比 1280 设计稿小约 20%；文字偏小。要么调 `window/stretch` 上限，要么整体放大字号 —— 这会影响玩法场景的缩放，属产品决策，我没有擅自改。
2. **首次进入（无存档）世界页偏空**：hero 卡按规则隐藏后，只剩两张世界卡，右下大片留白。建议加一句引导文案或让货架占满。
3. 世界页/图鉴在真机上仍是"左对齐内容列 + 右侧留白"（内容列已居中且限宽 1180，卡片少所以显得空）。
## 2026-11-24 U5（四）：真机截图归档 + 界面缩放

- 真机截图归档到 `docs/screenshots/ui-device/`：世界 / 创作 / 图鉴 / 手记 / 我的 / 世界详情抽屉 / 切后台恢复 / 连点后状态（Redmi Note 13 Pro，2712×1220）。
- **界面层缩放**：20:9 手机上逻辑视口被 expand 拉到 1600×720，界面按 1280 设计稿出图会偏小。`UITheme.set_scale(视口宽/1280)`（上限 1.4）统一作用于字号、间距、圆角；**未改 project.godot 的 stretch，也没碰玩法场景**。真机复测仍 60.00 fps / p95 16.67ms / max 16.67ms。
- 世界页无存档时新增一句引导「从下面任选一个世界，开始一段新的生命。」，避免 hero 隐藏后整页发空。
- 仍未做：`assets/ui/` 素材目录脚手架（图标/头像/纹理/插图/过渡五类 + 命名与尺寸规范）、冷启动与内存峰值测试。
## 2026-11-24 U5（五）：素材目录、预算测试、收尾

- 新建 `assets/ui/`（icons/avatars/textures/illustrations/transitions）+ README 尺寸与命名规范；新增 `scripts/core/ui_assets.gd`，**有文件用文件、没文件回退矢量**，头像已接上（放 paw.png 等即替换）。
- 新增 `tools/ui_budget.gd`：冷启动 2452ms、首页内存 57.5MB、100 次切页对象数零增长、抽屉 40 次 +34 对象（待收敛）、页签切换稳定。
- 删除重复的真机证据 dev-burst.png（与 dev-resume 同状态），避免"用同一张图冒充两次验证"。
- check.ps1 13/13 PASS。
## DSH审核与品牌V1修订

基于dsh/ui-shell be8ffce，在codex/ui-brand-v1独立工作区完成：新版品牌词汇与世界命名、纸色主题与边距、六种线条头像、默认昵称未名（不重置旧昵称）、81入口图、83衍生透明水纹、84纸色图标、推荐/继续双状态、保存失败与未来版本保护、菜单不计时、真实时钟性能采样。原DSH架构与世界目录继续复用；facts与玩法tuning零改动。
最终完整check.ps1 13/13 PASS；本机实际审阅五页和洄归截图。过程中的旧昵称断言与滚动恢复失败已定位修复，不跳过旧测试。没有接真机/安装APK/生成手记/增加完成数；真机性能门槛未验收。详细审核矩阵、已完成和剩余项见UI_DSH_AUDIT.md。

## 2026-11-25 真机安装与旧版清理

已覆盖安装org.hui.demo，真机主页与图鉴正常打开。原存档version5第4幕、个人档案version1共4张收藏保留。安装前备份四包files目录，归档本次outputs。按用户明确授权卸载org.hui.uishell、org.hui.baseline、org.hui.v3preview，三个均返回Success，最终仅org.hui.demo保留。
修复DSH check.ps1 UTF-8无BOM造成Windows PowerShell5.1解析失败；Android资源白名单原先遗漏新UI脚本，补齐scripts下运行时脚本并增加verify_ui导出清单断言。最终部署先13/13检查，再真实截图与引擎日志确认；没有清除主包数据、修改main或绕过Release门禁。
