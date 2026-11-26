# DECISIONS

2026-11-17：npm不可用，Canvas作为可替换玩法验证骨架；FastAPI已安装，避免新增依赖。无远程仓库；.git写权限阻止建分支。未调用付费API。


2026-11-22 M0：Godot 工程置于仓库根目录，使用 GL Compatibility 和 1280×720 的横屏基准。空白场景沿用既有米黄纸色。Android 用非 Gradle 导出预设和临时包名 org.hui.demo，覆盖 ARM64 真机与 x86_64 模拟器。导出过滤仅包含主场景及其依赖，后续引入 JSON 时需更新导出过滤并验证 APK 内的数据加载。
2026-11-22：检查使用独立 Godot 用户目录，仅依赖 Godot。配置和产物留在本机。截图辅助 GDScript 仅在 build 中生成。Android 部署暂用用户级设置备份与恢复，执行前关闭编辑器。

2026-11-22：开启 Android 必需的 ETC2/ASTC 导入，添加纸色水纹临时图标。部署前停止旧进程，日志采集失败仍报错，Godot/AndroidRuntime 错误或 Fatal 阻断部署，其他组件 Error 完整输出并提示复核。

2026-11-22 M1：2560×1440 地图与控制参数分别放入 maps/autumn_forest.json 和 tuning.json。canvas_items + expand 铺满超宽屏。狐狸使用四向原创绘本透明图集。M1.1 加速倍率 1.6、渐变 0.12 秒，右手释放保留摇杆，左手中断清空加速；资源消耗留待 M3 决定。

2026-11-22 M1.1：按控件外缘统一底部与侧边边距。以原较大边距 64 为共同基准，再增加 24，得到 88；两控件尺寸不同，中心高度随半径确定。

2026-11-22 M2：采用固定五幕约 7–8 分钟主线、14 个约定状态字段与 version/state 存档封装。临时文件校验后轮换主档与备份，坏档留诊断副本并新开局。Android 采用授权的 Debug 小按钮后备入口，入夜默认浅蓝 #C7DDF9。检查在 Autoload 工程上下文中解析脚本。

2026-11-22 M3：用户确认母狐对话后离开、act_progress/version 2 迁移、约2000单位气味路线与序章续句。嗅和交互按钮改为加速键上方/左上方的右拇指区域；母狐候选先单独审阅。

2026-11-22 M3落地：母狐素材已确认；嗅中心相对加速(-10,-154)，交互(-176,-154)，全部可调。保留地图障碍，暖色路线2053单位并按实际碰撞体留8单位余量；第一颗触发换幕，余下两颗仍可食用。以实际开始移动记录mother_left，不以计时伪造事件。

2026-11-22 M4：四项推荐与松鼠素材v1获确认。使用(410,190)/(440,225)、三簇抖叶、320单位感知范围、先保存选择再完成表现换幕；存档version3只增加act_progress第2幕。用户授权已将PR2–5顺序合入main，新分支从main b71b743创建。

2026-11-22 M4视觉修正：用户确认将松鼠局部南移至(430,340)、松果(460,375)，解决前景树冠遮挡，障碍不变，路线约1973单位/15.4秒。已授权本轮真机验收。

2026-11-22 发现系统：用户确认右上纸条、默认时长及队列不入档策略。存档version4仅新增discovered_facts；旧档补空数组，不回填历史发现。两条原文出处待核对且verified=false。PR6已合入main，codex/m4-discoveries从89741e0建立。

2026-11-22 M5：确认捕获且（选择完成或捕获后主动离区）才结束；选择允许移动、离开可收起未确认项，确认后锁定。捕获饱腹默认+16，等待3秒/窗口1.2秒；方向输入取消、后台重置未完成捕猎。version5仅补act_progress第3幕四字段，旧档不补事件。PR7经授权合并，新分支基于最新main cfd9a18；野兔独立预览须先确认。

2026-11-22 M5素材：用户确认野兔v1四姿态。第3幕使用已确认同侧点位，局部InteractionController避免附近旧浆果争用，纸条出现时暂隐本幕入口提示；不变更前两幕控件行为。捕获与选择立即保存，失败重试期间不重复结算或完成本幕。

2026-11-22 M5真机修正：探头使用常驻上层节点，避免贴洞时被狐狸完全遮挡；仅第三幕等待提示纵向偏移改为-115，回到旧幕恢复原值。所有原tuning分组值与素材检查点逐项比较一致。气味连续操作实测58.06fps，如实保留与60fps目标的差距，不用无头或静止帧率替代。

2026-11-23 M6：从已合并最新main 4089022创建独立分支。profile version1独立于旅程version5，旧发现时间null；重新开始保留个人档案，未完序章续句。未知更高档案版本保护为只读，坏主档尝试备份；正式包知识未核对即阻断。无账号/联网/新幕，原手感参数不变。

2026-11-23 Godot Creator：保留 DSH 0.2.2-rc.5 和 Godot 4.7.2。Godot 插件被当前 DSH 的依赖兼容检查拒绝，使用当前官方 Standard 预设组合文件工具、PowerShell 和 Godot CLI。新增独立验收场景，复用狐狸素材和现有工程检查。Git Manager 2.0.0 已安装并在 Web 页面出现，远程协作用 Git 与 GitHub 连接补充。新增场景暂用程序图形作为环境占位。

2026-11-24 PR #10 审核修复：旅程损坏与不存在分开显示；备份可恢复时优先恢复且保留坏主档。未来版本先于当前 schema 校验进入只读保护，所有写入及清除入口统一检查。清除全部数据保留旅程隔离副本和备份代际。正式 Android 部署参数 -Release 强制运行知识门禁。横屏键经 Godot 4.7.2 运行时核对已正确，保留键名并新增测试。

2026-11-24 PR #10 清除事务：清除全部数据改为两层暂存式事务。StorageTx 先重命名再提交，任一暂存失败整体回滚，提交后按既有约定保留旅程隔离副本与备份代际。事务以 .hui_clear_pending 标记区分「提交前中断需恢复」与「提交后残留可丢弃」。更高版本的主档、备份或临时档存在时拒绝清除。clear_all 返回结果字典，主页按状态给出准确提示；清除后默认档案重建失败不视为数据丢失。新增 check.ps1 第 k 项与 tools/verify_clear.gd，失败注入使用真实操作系统占用而非 mock。
## 2026-11-24 界面 U1：新外壳架构与实施决定

- **工作树隔离**：共享工作树（codex/ui-landscape-wen-hui）内有他人未提交改动（tuning/ui_text/app_shell、landscape_art.gd、wen_hui.gd、参考图），为避免互相覆盖，U1 起在独立 git worktree（C:\Users\Lenovo\Documents\HUI-ui-shell）上以分支 dsh/ui-shell 工作，提交仍进同一仓库。
- **主场景切换策略**：新外壳先作为 scenes/ui_shell.tscn 并行存在；tools/verify_m6.gd 仍针对旧 app_shell 内部实现断言，在把它移植到新外壳之前，scenes/app.tscn 保持旧壳，保证 main 随时可运行、check.ps1 11/11 不倒退。移植完成后一次性切换主场景（U1 收尾）。
- **页面实现方式**：五页均为脚本构建的 UIPage 子类（无独立 .tscn），减少场景文件与差异；页面预实例化后只切 visible/process。
- **主题来源**：data/ui_theme.json → scripts/core/ui_theme.gd 运行时构建 Theme 与令牌访问器（不生成 .tres，避免资源反复重存）。禁止任何控件落回 Godot 默认灰。
- **组件形态**：通用件用 UIKit 静态工厂（button/card/chip/progress/empty/coming_soon），弹层与导航栏独立成类（ui_sheet.gd、ui_nav_rail.gd）。
- **洄纹实现**：HuiTransition 用矢量绘制（不规则环 + 中心水滴），只动 position/scale/rotation/modulate，不引入着色器与位图；后续可整层替换为预绘贴图而不改调用方。
- **图标**：导航用自绘矢量线性图标（统一 1.6px 线宽、圆头），不混用 Emoji 与默认图标；assets/ui/icons 正式素材入库后按同尺寸替换。
- **字体**：本轮仍用内置回退字体；思源宋体/黑体未经确认不接入（授权复核见 docs/FONT_LICENSE_REVIEW_2026-11-24.md）。
- **性能浮层**：关于页连点版本号 5 次开启，采样写入 user://ui_perf.log，切后台/关闭时 flush。
## 2026-11-24 U1 收尾：双入口过渡方案

- scenes/app.tscn 已切换到新外壳（scripts/ui/ui_shell.gd），这是产品入口。
- 旧外壳保留为 scenes/app_legacy.tscn，**仅供测试**：	ools/verify_m6.gd（136 条断言，覆盖序章续播、暂停计时、卡片、手记、清除事务等游戏流程）继续跑在旧壳上，直到 U4 把新壳的游戏内界面补齐后一次性改指向 app.tscn 并删除旧壳。
- 新增 	ools/verify_ui.gd（23 条断言）覆盖新壳：五页预实例化、单页可见、隐藏页停 process、路由栈、返回键顺序（弹层→历史→世界→退出）、soon 入口进 ComingSoon、继续卡条件显示、连续 60 次切换稳定且无节点泄漏。
- 	ools/check.ps1 增加第 l) 步，汇总由 11 项变为 12 项；main 仍要求全绿。
- 修复：路由驱动的"程序化关闭弹层"原先只清了 overlay 状态、没关面板，导致返回键关不掉弹层；现由外壳监听 overlay_changed 反向关闭 sheet（测试中发现并修复）。
- 事故记录：U1 首次创建 app_legacy.tscn 时误从共享工作树拷贝了他人修改过的 app.tscn（缺 PageHost/GameHost/Overlay 三节点），M6 测试随即报 "Node not found: Overlay"。已改从 git show codex/m6-home:scenes/app.tscn 恢复原始场景。
## 2026-11-24 U2（进行中）：世界目录数据化

- 世界从 `data/worlds.json`（单文件）迁移到 `data/worlds/<world_id>/meta.json`（每世界一目录）。已迁移幼狐 `data/worlds/fox/meta.json`、新增占位 `data/worlds/permanganate/meta.json`（preparing）。
- **id 取舍**：幼狐旧 id 是 `autumn_forest`（facts.json、旧存档、旧 profile 都用它），而目录名按约定用 `fox`。为解决冲突，meta.json 增加可选字段 `legacy_ids: ["autumn_forest"]`，由 `WorldCatalog.canonical_id()` 归一；facts 的 world_id 暂不改，避免破坏已收集卡片。
- `scripts/core/world_catalog.gd`：扫描 data/worlds、校验 meta、playable→preparing→soon 排序、旧 id 归一、主题色读取。
- `data/worlds.json` **保留不动**：旧外壳（app_legacy + verify_m6 的 136 条断言）仍依赖它；等新壳补齐游戏内界面、旧壳退役时再删。
- 校验入闸：新增 `tools/verify_worlds.gd`（19 条断言），check.ps1 第 m) 步 → **13/13**。
- 夹具世界写在 `user://world-fixture/`，不进 data/worlds/，不污染仓库。
## 2026-11-24 U2 完成：世界详情抽屉与进入世界过渡

- 世界详情改为**右侧抽屉**：封面（有 cover 资源用图，否则主题色 + 首字）、名称 + 类型 Chip、副标题、`知识 x / y · 预计 N 分钟`、按状态给出操作（playable 且有档 → 继续 / 重新开始；playable 无档 → 开始；preparing / soon → 置灰并附一句解释）。
- 进入世界按规范串联：**封面放大 320ms → 洄纹 450ms → 场景就绪即切换**；`ResourceLoader.load_threaded_request` 与动画并行，动画帧里不做同步加载。
- 修复：进入世界原先用「帧数 × 0.016」估算超时，在低帧率真机与无头快速帧下都会误判。改为 `Time.get_ticks_msec()` 墙钟计时（8s 上限）。
- 测试：verify_ui 扩到 **29 条断言**，覆盖抽屉打开、置灰按钮、可体验世界有可用操作、进入世界后实例化、导航与页面隐藏、防重复标志复位；`--quit-after` 由 3000 提到 30000（wall-clock 等待会快速消耗帧预算）。
## 2026-11-24 U4 决定

- 返回键在游戏内优先于页面返回：`UIRouter.game_active` 为真时 `handle_back()` 直接发 `game_back`，由外壳打开暂停半页。
- 洄归仪式（RETURN）当前**没有真实触发点**：世界状态只有 `act_changed`，没有 journey_completed。因此仪式做成独立页面壳 + `show_return()` 接口 + 调试预览按钮，等玩法侧给出完成事件后再接线；在此之前不调用 `journeys_completed`，不虚增完成次数。
- 清除全部数据保持两步确认（第二步提示不可恢复），与 M6 事务测试一致；清除仍只清旅程存档，个人档案的清理由"清除全部数据"单独负责。
- 头像用 6 个汉字（爪/叶/水/果/月/星）做占位，统一线宽与圆形底，不引入 emoji；`assets/ui/avatars/` 正式素材到位后按同名替换。
## 2026-11-24 U5：真机安装被系统拒绝（未擅自改设置）

- 用独立包名构建了两个调试包：`org.hui.baseline`（旧壳 app_legacy）与 `org.hui.uishell`（新壳 app.tscn），APK 均生成成功（各 58.9 MB，包名/应用名经 aapt2 校验正确）。
- `adb install` 被系统拒绝：`INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`（小米 HyperOS 的"通过 USB 安装"授权/确认机制）。按任务约定**不擅自改系统设置、不刷机**，此步骤停在这里等用户授权。
- 手机当前前台运行的是 `org.hui.demo`（既不是本次分支的构建，也不是旧壳基线包），因此它的帧率只能作为"设备当前界面"的参考，不能当作本分支的验收数据。
- 已在该设备上采到"当前界面"基线：稳定 60 fps、p95 17.2–17.4 ms、最慢帧 18.4–30.3 ms、电池 26.1°C（静置主页 40s）。
- 另修：`ui_shell` 记录 `_last_instantiate_ms`，用于区分"实例化"与"场景入树"的开销（实测实例化 0.4 ms，长帧来自入树）。
## 2026-11-24 真机安装踩坑记录（U5）

- **MIUI/HyperOS 会拒绝增量安装**：`adb install`（Incremental/Streamed）报 `INSTALL_FAILED_USER_RESTRICTED`；改用 `adb install --no-incremental -r -t` 可以成功（本轮首次安装即用此法通过）。
- 该授权不是长期有效：卸载重装或过一段时间后又会回到 USER_RESTRICTED，需要用户在手机上确认"允许通过 USB 安装"的弹窗（或打开开发者选项里的 USB 安装开关）。**不改系统设置、不刷机**是硬约束，所以这里停住等用户确认。
- 启动 Activity 是 **`com.godot.game.GodotAppLauncher`**；`com.godot.game.GodotApp` 未导出，`am start` 会报 `Permission Denial ... not exported`（曾误判为启动失败）。
- 临时构建副本每次 `robocopy` 都会把 `export_presets.cfg` 覆盖回仓库版本，导致**包名悄悄变回 `org.hui.demo`**，进而出现 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`（与既有 demo 包签名/包名冲突）。构建脚本必须在每次同步之后重新打补丁（包名 / export_filter / export_path）。
- 设备上的 `org.hui.demo` 是他人构建，不属于本分支；它的帧率只能当"设备当前界面"的参考基线。
品牌V1修订：在codex/ui-brand-v1基于DSH be8ffce推进，保持其常驻页面、UIRouter、世界目录和两层存档，不移入此前Codex试验外壳。按用户最新指令不连真机、不过度探测；仅完整本机检查和必要截图。语义以后补品牌文档为准；默认未名只影响新档。修复保存失败销毁世界、损坏存档直接开始、菜单计时、delta性能口径、头像实时显示和默认灰输入框。图82/86只作为结构与线条参考，不将带标签整板直接拆为成品。图像编辑为衍生素材，来源与权属不伪造。字体先复用有OFL原版，不在UI调整中另行引入子集化工具链；后续减包单列。

万物入口调整：按用户明确偏好以直观对象名称取代文学名；保留品牌导航术语。首屏只承担进入万物的情绪与主行动，进度与内置游戏放二层。搜索先实现本地数据驱动分类，不接AI/服务器。横屏选择左侧图文横排而非底栏，避免牺牲短边高度；导航相对旧版加宽但纵向整体收紧并居中。新图标使用用户本轮图片，而非上一轮生成水纹，缩小主体以增加手机启动器安全余量。

- 2026-11-25：用户批准标题屏、暂停与返回、搜索和动效统一方案并要求安装真机。于codex/ui-flow-polish执行。保留导航侧栏和现有图标；标题屏与游戏内隐藏导航。普通退出不触发完成仪式；保存成功返回目录。修复HUD遮挡与剧情输入拦截暂停；减少动态效果偏好独立保存，不修改档案版本。

2026-11-25：按用户最新要求停止真机连接。字号调整为正文19/说明16/导航18，标题入口改横向编辑式排版。参考81的光环与倒影转绘为无卡片边界的原生绘制光、水面和植物边饰；目录双卡加大并加入对象简介。仅本机实际渲染预览，不将其标为手机已更新。

2026-11-26：当前产品UI取舍以docs/CURRENT_UI_REQUIREMENTS.md为准。独立整合分支统一66原图+6处局部微彩、最新导航及水纹图标；旧导航脚本从导出入口移除，仅保留历史/测试夹具。问洄独立窗口保留，未接在线服务。未修改main、旧工作区及知识核实状态。


2026-11-26：最新要求在已有万物入口前增加仅首次播放的生命之洄序章。沿用实际纸底 #F1E6CE 和现有66星盘，序章作为同场景覆盖层，结尾释放覆盖层不重载入口。万物原图不重新硬切旋转；序章三环使用独立轨迹运动。观看偏好独立存储，隔离测试不触碰玩家旅程。仅本轮序章范围，未改主导航或功能结构。

2026-11-26 V2：用户确认继续66.jpg并要求真实三环旋转，覆盖此前整图静态方案。使用现有 Pillow/numpy/OpenCV 离线去纸色、逐对象分层和同心圆修正，运行期不使用Canvas Shader去底或重建纹理。保持物件周向顺序；原图跨环构图无法直接安全旋转，个别人物/鲸鱼等按实际径向尺寸缩小，所有偏移与缩放留档。仅入口与序章交接，不改玩法、其他页面或发布门禁。按用户要求只做必要图像复查、集中角度专项和最终完整检查。
