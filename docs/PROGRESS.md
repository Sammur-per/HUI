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
## 素材工坊第一期（Asset Studio）

2026-11-24 在 codex/asset-studio-1 分支完成第一期基础建设，未改动 main、未合并 PR #10。

盘点结论：仓库仅有 9 个素材文件（5 张透明 PNG 图集/图标 + 3 份生成提示词 + 1 占位），无字体、无音频、无主题资源、无分层源件。四张角色图集统一 1269x1240，2x2 网格；母狐使用显式 AtlasTexture 区域。全部素材引用均为字面 res:// 路径，无动态拼接，因此任何改名移动都会破坏引用与导出清单。5 项视觉素材均无授权证据，登记为 review + legacy_in_use，不得标记 approved。

本期交付：asset_studio（8 区工作台，含 .gdignore 隔离）、assets/资产（14 类目运行时库）、docs/ASSET_GUIDELINES.md、docs/ASSET_PIPELINE.md、docs/ASSET_LICENSE_POLICY.md、docs/ASSET_CATALOG.json、tools/asset_lookup.ps1（检索 + 校验）、AGENTS.md 素材工作流章节。

验证结果
- tools/check.ps1 完整检查 11/11 PASS，游戏与既有引用未受影响。
- docs/ASSET_CATALOG.json 可解析：5 项素材、2 项程序绘制参考、3 个世界、5 条需求。
- tools/asset_lookup.ps1 -Validate 在 pwsh 与 Windows PowerShell 5.1 均 PASS，拒绝未确认授权却标记 approved 的条目。
- 检索实测：按中文名、标签、状态、类目均可命中。
- asset_studio 内未生成任何 .import/.uid，证明 .gdignore 生效。
- 未改动任何既有素材、场景、脚本、配置与导出清单；data/facts.json 及其 verified 状态未触碰。

未完成：Android 真机验收；首批原创素材尚未生成（需求已登记）；目录尚未接入 check.ps1 门禁（建议下一期作为第 l 项）。
## 素材工坊第二期：首批三项预览

2026-11-24 在 codex/asset-studio-1 完成首批素材的设计与预览，全部停在 review，未入库、未接入游戏、未改动任何既有素材与代码。

- 田鼠 HUI-FOX-BIO-0001：1269x1240 四向设计稿（与既有图集同格位 634.5x620），明确区分特征为短尾 0.07H、小圆耳 0.10H、钝吻、无颈、低伏；附与真实松鼠/野兔裁切的风格对照与现行占位头对比；最终 AI 提示词写入设计说明第 8 节。
- 纸张 HUI-SHARED-TEX-0001：512/1024 双规格透明叠加纹理，2x2 平铺接缝差与内部差异同量级（0.0047 vs 0.0040）；真实 1280x720 截图叠加对比确认不改 UI 布局。
- 水纹 HUI-SHARED-TEX-0002：512/1024 双规格，整数波数正弦保证横向无缝，纵向接缝差 0.0000（1024）。
- 字体 REQ-FOX-0001：完成选型与授权筛查，首选 Noto Serif SC（OFL 1.1，商用允许），备选思源宋体 CN Subset 与霞鹜文楷；项目当前仅需 351 个汉字，子集化后 <400KB；指出 OFL 保留字体名条款要求子集化后改名。未下载、未入库。

验证结果
- tools/check.ps1 11/11 PASS，游戏与既有引用零改动（git diff 对 assets/scenes/scripts/data/project.godot/export_presets.cfg 为空）。
- docs/ASSET_CATALOG.json 通过 -Validate：8 项素材（3 项新增均为 review）、2 项程序绘制、3 个世界、5 条需求；无未授权 approved。
- 预览由 tools/asset_preview_build.gd 以固定种子程序生成，可复现；asset_studio 仍在 .gdignore 内，未进入导入与导出。
- 未完成：三项均待人工确认（耳形/毛色/体长、纹理浓度、字体选型），确认后才入库与接入。
## M7 主页原型：万物之门

2026-11-24 在 codex/home-door-prototype 完成主页视觉改造原型，未替换正式主页、未改 main、未动 PR #10、未改存档服务。

设计：以未合拢的手绘墨环为主符号，环内是双树/地平线/水纹与唯一暖色的小狐狸。元素由 8 类压缩到 4 类（品牌、门、一个主操作、三个辅助入口），主操作按存档状态在「开启旅程 / 继续旅程 + 开启新旅程」间切换，无有效存档时不显示继续入口。竖屏与横屏两套排列按宽高比自动切换，竖屏时运行期把逻辑视口改为 720x1280 并在退出时恢复（project.godot 未改）。

动效全部为 transform/alpha 的 Tween：环呼吸 9.2s、内光 7.6s、微摆 18s、按下反馈 0.10s、开门过渡约 1.2s（品牌退场→内光增强→墨环放大至 1.62 并淡出→纸面覆盖→交回 AppShell）。无 _process、无粒子、无着色器。

验证结果
- tools/check.ps1 11/11 PASS，正式主页与既有功能未受影响。
- 适配审计（SubViewport 精确渲染）：720x1280、720x1560、1280x720、540x960 与有存档态共 5 组，按钮全部 ≥48、无越界、无文字裁切、墨环完整在屏内。
- 12 张实际渲染截图：4 种尺寸 + 有存档态 + 5 帧开门动画 + 新旧对比图，位于 docs/screenshots/home-door/。
- 素材目录新增 2 项原型素材（review + PROCEDURAL），资产名校验通过。
- 未完成：衬线字体未接入；底部三入口与个人档案在原型中只弹提示；交接仍走 AppShell 顶部入口；未做 Android 真机验证。
## M7 主页 V2：动态绘本世界

2026-11-24 在 codex/home-door-v2 完成万物之门主页第二轮升级，仅动独立原型与其专属素材。

环内插画拆为 7 层同址素材（远景/雾/中景/树冠/近景/前景 + 仅环墨环），墨环笔画与 V1 完全一致（同代码同 seed），环内小狐狸移除，生命感改由环境表达。动效全部为 Tween：雾 α 与缩放、树冠 ±0.30° 摇摆、近景 +0.14°/-0.10°、前景反相摆动、墨环呼吸与微摆、内光呼吸，周期互不相同（4.4–11.0s），无 _process、无粒子、无着色器。

验证结果
- check.ps1 11/11 PASS；正式主页、AppShell、存档服务、project.godot、导出清单零改动。
- 四尺寸适配审计：720x1280 / 720x1560 / 1280x720 / 540x960，墨环均在屏内，按钮 0 个 <48，0 越界，0 文字裁切，每尺寸 8 层。
- 静止性能（桌面 GPU 1280x720，240 帧）：平均 6.94 ms/帧、P95 8.02 ms、最大 18.60 ms。
- 11 张实拍：4 尺寸 + 2x 细节裁切 + 有存档态 + 5 帧开门 + V1/V2 对比，位于 docs/screenshots/home-door-v2/。
- 素材目录新增 2 项（分层森林 HUI-SHARED-ENV-0001、仅环 HUI-SHARED-UI-0004），均 review + PROCEDURAL，校验通过。
- 未完成：Android 真机未验收；字体未接入；树冠仍为程序团簇，待插画师重绘。
## M7 主页 V3：环内森林笔触研究（预览，未接入）

2026-11-24 在 codex/home-door-v3 交付 V3 视觉预览。本轮首要结论：**本环境没有图像生成能力**（无图像生成工具、无本地推理栈、无图像 API Key），因此没有产出 AI 原创美术；交付物是程序化笔触研究，已在素材说明与目录中明确标注 not-ai-generated / not-final-art。

内容：树冠与灌木由 V2 的椭圆团簇改为笔触构建（水彩底色 + 弯曲枝干 + 三遍笔触 420–1900 笔/丛 + 飞散叶尖），草改双层两相位，远/雾/前/环四层字节复用 V2（构图与墨环不变）。预览通过运行时替换贴图实现，场景文件与 V2 素材均未改动。

验证结果
- 预览：720x1280 竖屏、1280x720 横屏、2x 环内细节、V2/V3 并排对比，另含 7 层独立预览与总览接触表，位于 docs/screenshots/home-door-v3/ 与 asset_studio/生成/HUI-SHARED-ENV-0001-v3/。
- 素材目录新增 HUI-SHARED-ENV-0002（review，PROCEDURAL），校验通过。
- 字体复核：docs/FONT_LICENSE_REVIEW_2026-11-24.md，维持 Noto Serif SC + OFL 1.1 结论，补充 1.002 版本分界与子集改名要求；仍未下载、未接入。
- 未完成：正式美术需真人插画师或图像模型按分层规格执行；Android 真机未测；V3 未接入任何场景（按"先交付预览"要求）。