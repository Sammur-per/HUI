# 洄（HUI）Android Demo

玩家成为秋末森林的幼狐，沿单一固定主线在约 7–8 分钟内经历清晨窝边、上午林间、正午溪边、黄昏林深处转折、入夜回窝五幕。贯穿心愿为「天黑之前，带一点吃的回去」。幕数驱动时间，不设置实时倒计时或强制赶幕。最后在「洄归」翻阅约 200 字的生命手记。目标日期为 2026-12-05，团队三人，非全职。平台为 Android 横屏，Godot 4.7 标准版、GDScript、2D 俯视角。

## 系统

1. WorldState 维护五幕与对应时间段、饱腹、警觉、带回食物数、位置、心愿、剧情标记、母狐关系与事件日志，支持版本化 JSON 存读档。
2. 玩家用摇杆移动、点击交互。「嗅」显示食物、危险和同类的气味轨迹。
3. 浆果、田鼠洞、溪水、落叶藏身处各有确定性规则结果。
4. 母狐、野兔、松鼠、猫头鹰和老獾各自运行规则状态机。母狐引导，猫头鹰构成威胁。AI 仅生成反应短句或动作描述。
5. EventDirector 根据 WorldState 生成候选，AI 从候选中选择事件。客户端检查结果是否同时满足 `data/events.json` 白名单和当前世界条件。
6. `data/facts.json` 存储经核验的狐类生态知识，随事件自然出现。AI 仅引用条目，知识内容取自表内。
7. 洄归读取当局日志生成个性化手记，避免说教与流水账，失败时使用日志驱动的预写模板。界面采用翻页设计。

地图、NPC、事件和知识以 `data/` 下的 JSON 为内容源。游戏规则用传统逻辑实现。客户端所有 AI 功能只通过 AIService，支持 mock 和失败兜底。未来由 `server/` 内的极简代理调用 DeepSeek，密钥仅在服务端保管。校验玩家输入、固定 JSON 结构及允许的事件或知识 ID。超时、预算耗尽、断网或无效结果均触发兜底。

## 里程碑

| 阶段 | 交付 |
| --- | --- |
| M0 | 初始化文档和工程，导出并安装空白 Android debug APK |
| M1 | 森林、幼狐摇杆、相机跟随、碰撞和手机运行 |
| M2 | WorldState、昼夜色调、存读档和事件日志 |
| M3 | 序章与第1幕清晨窝边：母狐、浆果互动、气味教学；其余互动留待后续 |
| M4 | 第2幕上午林间：松鼠、一次性松果选择与结果存档 |
| M5 | AIService mock、代理、兜底、NPC 反应和 EventDirector |
| M6 | 生态知识、结束条件、手记与翻页 |
| M7 | 统一 UI 与过渡、音效占位、性能检查、测试清单和 release APK |

Demo 验收覆盖约 7–8 分钟固定五幕流程、断网通关、游玩选择对事件与手记的影响，以及全部 AI 输出的校验。视觉规范见 [style.md](style.md)。

## M2 状态与存档结构

WorldState 为 Autoload 单一数据源。存档外层固定为 `version`（当前为 4，兼容迁移 1–3）与 `state`。state 严格包含下列14个基础字段、M3 约定的 act_progress 与发现系统的 discovered_facts，读档拒绝缺失、未知字段、错误类型、非有限数和越界数值。

| 字段 | 类型、初始值与范围 |
| --- | --- |
| act | 整数 1–5，初始 1 |
| time_of_day | 与幕数依次对应清晨、上午、正午、黄昏、入夜 |
| satiety | 数值 0–100，初始 70 |
| alertness | 数值 0–100，初始 10 |
| food_count | 非负整数，初始 0，上限 2147483647，保证 JSON 往返精确 |
| player_position | 仅含数值 x、y，位于当前地图可行走边界内，初始使用地图 spawn |
| wish | 非空文本，初始为「天黑之前，带一点吃的回去」 |
| left_acorn_for_squirrel | 布尔，初始 false |
| talked_to_hare | 布尔，初始 false |
| hide_duration | 非负有限秒数，初始 0 |
| hid_in_time | 布尔，初始 false |
| gave_food_to_mother | 布尔，初始 false |
| relations | 仅包含 mother，数值 -100–100，初始 0 |
| event_log | 有序数组，初始为空。每条严格含 id、act、time_of_day、description |

事件表结构为 `{"events": ["met_mother", "smelled_berry", "ate_first_berry"]}`，ID 非空、唯一、使用小写字母数字与下划线，首字符为字母。统一 log_event 接口校验白名单和非空描述，再追加当前幕数与时间段。允许合法事件重复发生；不按幕数重排。诊断信息写入运行日志，不伪造剧情事件。

SaveService 提供 new_game、load_game、save_game、clear_save。主档 user://save.json，临时文件 .tmp，上一份有效档 .bak。先写临时档并重新校验，再替换主档；写入失败保留旧档。换幕与切后台保存，保存前同步位置。无档创建新游戏，坏档或未知版本保留诊断副本并回退新游戏，清除接口覆盖主档、备份与临时档。测试使用独立目录，不接触玩家存档。

TimeDirector 将 act 映射到 tuning.json 的五组环境色调，默认过渡 1.5 秒。入夜使用柔和浅蓝，保留角色、树干与岸线对比度；HUD 保持原色。读档立即恢复对应色调，换幕平滑过渡。开发入口仅在 Debug 包可用，桌面 F1–F5；Android 若无直接 Intent 接入则使用小型切幕按钮。正式包不提供调试操作。

## M1 数据与运行约定

`data/maps/autumn_forest.json` 是 2560×1440 的有限地图。`size` 和 `spawn` 为两元素坐标数组，`decoration_seed` 固定纸纹、草叶的位置。`obstacles` 内每项含 `type`（tree、rock、water）、`position`、`radius` 和 0–3 的 `variant`。树干碰撞半径为树冠半径的 0.3，石头为 0.82，水面使用与岸线一致的不规则多边形，完全不可进入。脚本验证字段、类型和数值范围后生成场景。

`data/tuning.json` 集中管理玩家速度与碰撞半径、摇杆半径/旋钮半径/死区/边距、相机平滑速度与缩放、狐狸显示高度与行走摆动，以及目标帧率与调试采样间隔。单位为逻辑像素和秒。默认速度 128，每秒走 128 单位，无遮挡横穿地图约 20 秒。修改后重新运行检查并部署。

主场景包含 Ground、Boundaries、启用纵向排序的 Actors（狐狸和障碍）、空的 Interactables/NPCs/ScentLayer，以及独立 HUD。固定摇杆捕获单根手指，其他手指不抢占，松手和失焦归零。WASD 按物理键位移动，对角速度归一化。超宽屏使用 canvas_items + expand；相机限于地图边界，极端宽高比会提高最低缩放以避免露白。

Debug 包每 10 秒输出 `HUI_PERF`，包含平均帧率、P95/最大帧间隔、帧数、采样时长、移动距离、碰撞帧数和位置。采样只用于 M1 性能验收，release 不采集。移动距离包含调试测试中的位置重设，性能测试必须使用正常输入移动。

`tools/verify_m1.gd` 在真实主场景运行 WASD、对角速度、四向、三类碰撞、四边和相机边界、摇杆多指/死区/失焦回归。触摸事件以逻辑视口坐标直接送入摇杆，真机触屏另用 adb 输入验证。互动、场景切换和 AI 随后续里程碑实现与验收。

## M1.1 加速

右下角为 120 逻辑像素的圆形风纹按钮，与左侧摇杆的底部外缘齐平。两侧使用较大的横向安全区避让量，外缘到安全区的侧边和底部边距均为 88 逻辑像素。按住右侧按钮或 Shift 时加速，松手渐变回正常速度，行走摆动随实际速度加快。按钮按下时缩小并改变纸色。每个触控控件独立捕获手指，右手松开保留左手移动；左手结束、触摸取消、失焦或进入后台时清空加速状态，需要重新按下。当前不消耗资源。

参数均位于 tuning.json。player.sprint_speed_multiplier 默认为 1.6，sprint_accel_time 与 sprint_decel_time 均为 0.12 秒；sprint.sprint_button_size 为 120，sprint_button_margin 与 joystick.margin 均为 88。边距指安全区域内控件外缘到侧边和下边的距离。参数以启动时读取为准，修改后重新运行和部署。

## 待决定

- 后续是否让加速增加警觉值或消耗饱腹，待后续互动规则讨论；本次 M3 第1幕仍不消耗资源。

## M3 清晨窝边

本轮制作序章与第1幕样板。流程为序章、靠近母狐、对白、母狐开始离开、嗅到浆果、跟随气味、吃第一颗、进入第2幕占位。序章采用已确认十句原文，点击推进；两条心愿原文换行连接写入 wish。中断后从当前句继续，完成或跳过后不重播。母狐独立四向绘本素材已获确认。

存档升级为 version 2，新增已批准字段 act_progress，结构为 {"1":{"intro_index":0,"mother_route_distance":0.0,"berries_remaining":3}}。intro_index 为 0–10 的已确认句数，mother_route_distance 为离场路线累计逻辑距离，berries_remaining 为 0–初始数量。version 1 保留原14字段并补充默认进度，不补造剧情事件。序章推进和关键事件保存，母狐路径与浆果数量可读档接续。

data/intro.json 存 id/text/is_wish；interactables.json 存 id/type/position/trigger_radius/prompt/result_event_id/first_result_event_id/quantity；dialogue.json 以对话ID映射 speaker/text；scents.json 存来源、颜色、宽度和路线点；acts/act1.json 存母狐位置、离场路线、对话引用、浆果引用、下一幕。执行结果只接受已知类型与白名单事件。

出生点与窝位于 (260,420)，母狐 (430,430)，浆果 (1900,1150)。地图几何保留。暖色气味沿2053单位林间路线（按玩家半径额外留8单位间距验证碰撞）向玩家流动，正常跟随约15–20秒，允许抄近路与冲刺。母狐沿另一条路线走向林深处，灰冷余味沿实际行走段淡去。

浆果3颗，每颗饱腹+8，上限100，食物携带数不增加。第一颗写 ate_first_berry，其后真实消费写 ate_berry。序章、遇见母狐、开始离开、首次嗅到浆果和第1幕完成分别记录 prologue_done/met_mother/mother_left/smelled_berry/act1_done，均通过 log_event。嗅入口在母狐开始离开后开放，嗅到浆果后可吃。吃第一颗后 change_act(2)，显示「（第二幕待续）」并继续自由活动。

嗅持续6秒，末段淡出，结束后冷却2秒；复用固定上限的轨迹数组。嗅按钮位于加速键左上方，交互按钮紧邻其左侧，布局与时长放 tuning.json。电脑 Space 嗅、E 交互。序章接管输入，完成后恢复既有控制。Debug 顶部按钮长按重开新游戏，短按切幕。


## M4 上午林间（已确认）

本轮仅第2幕。第1幕吃浆果后切上午，显示「林子里有沙沙的声音」；松鼠挖土、靠近自语、嗅出松果、打开两项选择、立即保存分支结果、播放动作/对白，最后记录act2_done切正午，显示「（第三幕待续）」。不增加AI、音效或其他幕。

松鼠(430,340)，松果(460,375)。沿现有障碍空隙的建议路线1973单位，普通速度约15.4秒，允许抄近路/加速。配置三簇轻抖落叶辅助发现，不移动地图障碍。松果感知半径默认320，只有第2幕气味视图开启且实际进入范围才记录smelled_acorn；首次会面先记met_squirrel。

act2.json配置位置、路线、落叶位置、对白ID、交互ID、选项文案与结果、下一幕和文本；interactables新增squirrel_acorn(type=acorn,quantity=1)，scents新增acorn_scent，dialogue新增两条原文。结果仅允许take/leave、固定增量/标记/白名单事件和已知表现，禁止执行数据中的任意代码。

存档version3，无新顶层字段。act_progress新增"2":{"dialogue_done":false,"choice_done":false,"choice":"","acorn_present":true}。choice只接受空串/take/leave，已确认必须移除松果。v2严格校验后补默认项；v1经兼容链升级，保留原字段、幕数和日志，不造事件。get_progress/update_progress可指定幕，默认1保持旧调用兼容。

拿走：food_count恰好+1，left_acorn_for_squirrel=false，记录took_acorn，松鼠低头抚土3秒且无对白。留下：food_count不变，标记true，记录left_acorn，播放「谢了，小家伙。溪边那个洞，上个月我看见过田鼠。」约8秒，可点收起。选定当次锁定并整组保存；存档失败不重复结算、不推进幕。读档choice_done且仍在第2幕时恢复该分支表现，结束后act2_done与change_act(3)，不重复加物品。未确认的选项不记选择，读档可重新打开。

通用ChoicePanel只返回choice_id，两个182×64纸质按钮竖排，间距10，位于交互按钮处及其上方、嗅按钮左侧。只暂停玩家移动并清空持有输入，其他世界表现继续。无倒计时、默认项或点外关闭，失焦取消按压。数值集中tuning.act2/choice。保留摇杆、加速和嗅时长/冷却，复用现有文字、气泡、气味与交互组件；共享HUD由主场景引用，幕导演仅编排本幕。


## M4补充：发现知识（已确认）

facts.json仅有两条用户原文：fox_scent由smelled_berry触发，squirrel_cache由smelled_acorn触发。每条严格包含id/text/trigger_event/source/verified；本轮source均为「待核对」，verified均为false，不新增或改写文案。未核对的知识在检查中输出WARN，不阻断游玩。

WorldState.log_event成功后在同次状态更新中追加尚未发现的知识ID，再发fact_discovered信号。discovered_facts为新增顶层字段，按发现顺序、无重复、只含facts白名单ID；get_discovered_facts返回副本供后续洄归读取。不扫描旧日志，不在事件被拒绝时触发发现。

存档version4，version1–3迁移补空数组，不补造发现。新游戏清空；加载不发发现信号。仅持久化发现列表，不持久化展示队列：切后台暂停当条计时，返回续显；冷启动/读档清空展示队列，不重播已发现知识。

HUD复用一张纸条，排队逐条展示，不暂停或处理输入；不改变第1幕导演、移动、碰撞、相机、摇杆、加速和嗅参数。tuning.discovery集中控制宽560、正文20、标记16、右侧安全边界内48、顶部92、淡入0.25秒、停留4秒、淡出0.6秒。文字自动换行，位置适配安全区。

AI只能引用facts.json已有条目，不得编造。每条知识必须有出处并经过人工核对后才可标记verified=true；代码不能代替人工确认，检查拒绝verified=true仍配占位出处。

## M5 第3幕「正午·溪边」

复用现有对话、交互、气味、选择、发现及存档组件；不改第1、2幕手感。本次不接AI，不做猫头鹰、躲藏或主页。入口提示「溪水的声音近了」，完成后进入第4幕占位。

候选点位：野兔(1780,650)，指路田鼠洞(1560,640)，未指路洞(1880,1100)，均在溪水同侧。后者以基点加tuning偏移(320,460)计算，感知范围与强度分别建议420/1.0及220/0.65。点位、树冠遮挡和实际路线仍需运行验收，水面完整阻挡。野兔每12秒僵住望天约3秒；靠近触发met_hare与一次选择，未确认走远可收起再返回，选定即锁定。听取原文「吃饭的时候，也要听着天上。」并设置talked_to_hare；不听不造对应事件。选择不暂停移动。

捕猎为本幕局部流程：空闲→伏下等待3秒→扑击窗口1.2秒→捕获；方向输入取消伏下，错过可无限重试，无资源惩罚。捕获恰好food_count+1、饱腹+16（上限100），立即保存。扑击仅视觉表现，不向水中位移。切后台或未完成读档回到空闲，不保存短时窗口。捕获且已做野兔选择，或捕获后主动离开溪边区域（中心1750,800、半径560、持续1.5秒），才结束本幕；听取分支先显示完台词。全部调参集中tuning.json，act3.json引用参数。

存档version5，无新顶层字段。act_progress新增"3":{"vole_caught":false,"hare_choice_done":false,"hare_choice":"","hare_dialogue_done":false}；hare_choice仅空串/listen/skip。版本1–4补齐默认值，保留已有状态和发现，不补造事件。新增白名单met_hare、smelled_vole、caught_vole、talked_to_hare、act3_done；事件仅在真实触发后记录。

facts.json原样增加hare_eyes与fox_hearing，分别由met_hare/caught_vole触发，source均「待核对」、verified均false。继续通过已验收的发现队列展示。新增act3数据校验、捕猎时序与重试、两选择、两洞位、读档去重及迁移测试；真机验收要求覆盖四种组合。

节点与职责：ForestWorld持有Act3Director，Actors下仅新增HareVisual与VoleHole；VoleHunt为四阶段本地计时对象，不创建反复销毁的节点。主场景仍持有唯一ScentView、DialogueBubble、TextSequence与DiscoveryNote；第3幕另一个既有ChoicePanel实例返回listen/skip，InteractionController的本幕对象列表仅含田鼠洞，防止旧浆果抢占按钮。Act1Director仅增加幕数分派，Act2Director在第三幕让出HUD。

act3.json字段：hare_id/hare_position、hole_id/hole_base_position、hole_variants（guided/unguided，各引用offset_key/range_key/strength_key）、scent_id/dialogue_id、next_act、region_center、hunt（wait_key/window_key/satiety_key）、approach_path、hole_paths、choices、text。位置偏移调参后，气味首点自动跟随实际洞位；路径其余点保持地图配置。interactables增加vole_hole/hare，复用id/type/position/trigger_radius/prompt/quantity/result_event_id。捕猎交互文字随本幕状态切换，嗅时长与冷却完全复用原值。

选择、捕获、首次事件后保存；失败保存保留内存结果并重试，不能再次加食物或越过失败推进下一幕。未完成听取对白读档续播，完成后不重播；未确认的选项不持久化。野兔在本幕结束后仍留在原地警惕。开发版切幕仅是调试入口，不伪造前序事件；完整体验须长按Debug新游戏开始。
