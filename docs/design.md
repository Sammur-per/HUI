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

## M6 主页、个人档案与知识卡片（已确认）

2026-11-23登记。本节取代此前主页方案；目前只登记数据契约，不修改运行时格式、入口或前三幕玩法。用户将自行按PR #2→#8顺序处理合并；收到合并完成通知后，才从最新main创建codex/m6-home并开始实现。不得代为合并。

2026-11-23实施前核对：用户已通知PR #2–#8全部在main；git fetch后本地main与远程均为4089022c3dee05ee12df92a1b318a9b57ddac209，codex/m6-home由此创建。以下数据契约已登记，开始实现，不调整前三幕的玩法与手感参数。

### 两层存档

旅程继续使用WorldState与user://save.json（当前version5）。个人档案独立使用ProfileService与user://profile.json，初版version1；不把个人档案字段放进WorldState。profile根对象包含以下字段，无账号、联网或上传信息：

```json
{
  "version": 1,
  "nickname": "旅人",
  "avatar_id": "paw",
  "collected_facts": [],
  "journals": [],
  "stats": {
    "journeys_started": 0,
    "journeys_completed": 0,
    "total_play_seconds": 0.0
  },
  "settings": {
    "master_volume": 1.0
  }
}
```

- nickname为去除首尾空白后的1–8个Unicode字符，不接受换行或控制字符，仅在本地保存。avatar_id只接受paw/leaf/ripple/acorn/moon/star六个内置图标。
- collected_facts为按首次收集顺序排列的对象数组，每项恰有id与first_discovered_at。id引用facts白名单且唯一；新发现时间为UTC ISO 8601字符串，例如2026-11-23T01:23:45Z，显示时转换本地时间。旧旅程没有发现日期时填null，固定显示「旧旅程导入，时间未知」，不使用导入时间冒充发现时间。
- stats两项旅程次数为非负整数，total_play_seconds为非负有限数。开始或确认重新开始成功后journeys_started加一；继续与启动不加次数。仅统计森林在前台且未暂停的游玩时间，主页、子页、序章与后台不累计。完成数留待真实旅程结束接入，本次不虚增；不根据旧档推测历史旅程次数或时长。
- settings.master_volume为0–1有限数，默认1.0，设置后作用于主音量并保存。不新增未经要求的设置项。

首次生成有效个人档案时，读取并校验现有旅程，将其中discovered_facts按顺序、去重合并为时间null的收集记录；不扫描事件日志造发现。新发现沿现有log_event成功路径同时进入旅程发现列表与个人档案；去重保留已有首次时间。两份文件不能假定为一个原子事务：写入失败要保留原档并记录失败，恢复时对已存在的旅程发现与档案做去重补齐，不覆盖已知日期、不再次计数。

profile采用与现有保存机制一致的临时写入、重新校验、备份轮换与失败回滚；主档损坏时保留诊断副本并尝试有效备份，两者均无效才恢复默认档案。未知未来版本不得静默覆盖。独立测试读写一致、备份恢复、坏档、旧旅程导入与重复加载不重复收集。

「重新开始」只清除本次旅程主档、备份及临时档，保留个人档案、卡片、手记、设置；确认后创建新旅程。「清除全部数据」是独立操作，提示会删除知识卡片与手记，并二次确认；确认前不删除任何文件，确认后清除两层有效存档及可能恢复旧数据的备份、临时档、诊断副本，回到全新主页。

### 世界与界面数据

data/worlds.json根对象为worlds数组；各项字段为id、name、subtitle、duration_seconds、playable、entry_scene、icon_id。id唯一，duration_seconds为正整数或未定时的null，playable为布尔；可玩世界必须指定存在的入口场景。幼狐世界id采用autumn_forest，入口复用res://scenes/main.tscn；马克笔、一棵树作为不可玩卡片，不创建游戏场景，入口为null。主页只允许进入playable=true的世界。

data/ui_text.json以稳定snake_case键保存主页、暂停、设置、档案、卡片、确认框和空状态文案；包含slogan「历万物之生，见天地之广」、不可玩提示「还在路上」、不可输入提示「想成为什么？敬请期待」。不在控件脚本里复制产品文案。

data/tuning.json将为主页布局与动效、知识卡片、档案页、暂停菜单、转场分别登记分组；尺寸、间距、翻转/淡入时间、叶片速度与水纹参数集中配置。触控区域至少48逻辑单位，基于安全区布局，落叶对象复用且最多8片，翻页转场默认约0.6秒。现有player/joystick/sprint/scent/act1/act2/act3等分组的玩法与手感值不修改。

### 知识卡片契约

facts.json每项保留id/text/trigger_event/source/verified，新增title、world_id、act、hint、icon_id以及背面需要的source_title。text沿用当前已确认文案，包括单独更新的fox_hearing，不在M6重写。world_id引用worlds白名单，act为1–5整数，icon_id引用统一线条图标白名单；source_title暂缺时为「待核对」，不编造出处，verified保持false。

| id | title（原样） | hint（原样） | world_id | act | icon_id |
| --- | --- | --- | --- | --- | --- |
| fox_scent | 嗅觉 | 清晨的林子里，用鼻子找找看 | autumn_forest | 1 | scent |
| squirrel_cache | 藏起来的松果 | 林间有沙沙的挖土声 | autumn_forest | 2 | acorn |
| hare_eyes | 两侧的眼睛 | 溪边有只总在警惕的兔子 | autumn_forest | 3 | eyes |
| fox_hearing | 听见的声音 | 在溪边，静下来等一等 | autumn_forest | 3 | hearing |

按世界分组，以个人档案判断是否收集；总数来自该世界facts定义。已收集正面展示图标、标题和正文，背面展示source_title、世界/幕数和首次发现时间，支持放大与左右切换。未收集仅显示半透明剪影、「尚未发现」与hint，不泄露title、text或来源。Debug对verified=false显示「待核对」角标；Release不显示角标，但正式发布检查必须拒绝任何未核对条目，不能通过改显示逻辑绕过来源要求。AI仍只能引用facts中已有条目。

### 洄归记录与导航边界

journals本次不创建或追加记录，只读取并保留合法数据。每项格式如下，discovered_fact_ids是去重的知识ID数组：

```json
{
  "id": "journal_example",
  "world_id": "autumn_forest",
  "date": "2026-11-23T01:23:45Z",
  "title": "手记标题",
  "body": "手记正文",
  "closing_line": "结尾话语",
  "discovered_fact_ids": ["fox_scent"]
}
```

列表显示日期、世界名、标题和结尾话语，阅读复用文字/翻页表现；空状态原文「还没有手记。走完一段生命，它会出现在这里。」此示例只定义结构，不作为玩家记录写入。

AppRoot计划持有PageHost、Overlay与PageTransition；PageHost切换主页、个人中心、卡片、记录、设置与原森林，Overlay统一管理暂停、确认框和卡片放大。开始→新旅程序章；继续→已完成序章直接进森林，未完成则续播当前句。游戏左上暂停入口避开安全区，菜单为继续/回主页自动保存/重新开始二次确认。Android返回键在森林打开暂停、子页回上一级、主页二次确认退出；转场和失焦清除持有触控，保留Debug切幕入口。若回主页保存失败，不静默销毁唯一未保存的旅程状态。

实施与验收按用户优先级推进：两层存档与主页导航→知识卡片→个人概览及记录壳→克制动效/转场→昵称/头像。check增加worlds、facts新字段、ProfileService与迁移/去重/重开隔离/坏档/继续流程测试；旧fox_hearing原文断言在M6编码时同步为已确认新文案。真机覆盖新装、开始、暂停回主页、继续、重开确认、卡片保留及返回键，主页和卡片页各采样2分钟，附五类截图，更新PROGRESS与DECISIONS后停在M6。当前不运行这些未实现的M6验收，也不宣告通过。

## 旅程存档的读取与保护

旅程 version=5。SaveService.peek_save 区分 valid、missing、corrupt 和 future；无存档才能直接开始。损坏主档先隔离再恢复有效 .bak，原备份字节保留。没有有效备份的损坏存档在主页明确提示，重开须确认。比当前支持版本更新的旅程进入只读保护，主页禁用开始/继续，旧版禁止清除、覆盖和重置该旅程。

清除当前旅程及全部数据都通过 SaveService 检查。隔离文件 .corrupt.<timestamp> 与备份代际 .bak.preserved.<timestamp> 保留在本机，不作为当前旅程读取，不自动清理。此行为让正式数据清除保留可人工恢复的旅程副本。

## 本地数据清除事务

「清除全部数据」跨越两层存储（旅程 version 5 与个人档案 version 1），必须作为一次事务执行。StorageTx 先把两层中属于当前存储族的每个文件重命名为 <文件>.clearing.<tag>（可逆），全部重命名成功后才提交；任一重命名失败就把已暂存文件改回原名，两层都回到清除前状态，不会出现旅程已毁、档案仍在或相反的部分清除。提交阶段按约定保留旅程的 .corrupt.<timestamp> 与 .bak.preserved.<timestamp>，个人档案族（主档、备份、临时档、诊断副本）全部移除后写入默认档案。

事务开始前先检查两层是否存在更高版本（主档、备份、临时档任一），存在即拒绝清除并保留原文件。事务用 user://.hui_clear_pending 标记：标记存在说明上次清除在提交前中断，启动时先恢复所有 .clearing.<tag> 文件；标记不存在说明提交已完成，残留暂存文件按垃圾清理。清除成功后重新写入默认档案失败时，数据已清除但结果为 profile_recreate_failed，主页提示下次启动重建，不静默覆盖未来版本。

主页按结果给出准确提示：成功、已回滚、回滚不完整、被未来版本拒绝分别对应 clear_done、clear_failed、clear_partial、clear_future。tools/verify_clear.gd 用真实磁盘和操作系统级失败注入（占用文件令重命名失败）覆盖正常清除、逐层失败、中途回滚、未来版本、隔离副本、中断恢复与重启后状态，作为 check.ps1 第 k 项。

## 2026-11-27 · World Engine v1 首个垂直切片

新增 WorldSpec v1（data/world_engine/schema.json 与 contract.json）约束数据而非执行生成代码；Python 与 Godot 两端校验。当前仅注册 forest_fox_v1 的 animal/explore 模板，其他类别虽有协议枚举，尚无可执行模板，不能伪装为狐狸。固定合格地图与可达锚点，AI 可规划名字、描述、目标、规则、实体位置及事件，不声称生成任意美术或完整新地图。

服务端 server/world_server.py 仅监听127.0.0.1:8788，用当前 Windows 账户 DPAPI 凭据调用 DeepSeek；不向 Godot 传密钥。不安装运行时依赖。生成失败不偷偷降级，离线示例必须主动选择。结构失败最多修复一次；同一模型/协议/契约/愿望命中缓存不再次计费。

HUIWorldSession 从合法动作日志重建资源、目标与知识；实际距离约束互动。生成旅程独立保存在 user://world_engine/，不写旧章节 WorldState/SaveService。存档临时验证再提升，保留带时间戳备份，遇到不可读或未来主档禁止覆盖。主档缺失时尝试可读备份；不承诺自动恢复损坏主档。洄归先幂等保存个人档案手记，再保存完成标记，失败可重试。手记当前根据实际动作确定性生成，非 AI 编造事件。既有知识核实状态和正式 Release 门禁保持不变。

当前 Android 客户端不能直接连接 Windows 的127.0.0.1；真机开发可使用经确认的 adb reverse tcp:8788 tcp:8788；正式版仍需部署受保护服务端、身份认证和服务端用量限制，当前本机代理不构成线上后端。


## World Engine M3 · 动态体验设计（2026-11-27）

继续既有狐狸模板，按真实互动/首次到达区域触发后续DeepSeek请求，不逐帧调用。每次旅程最多3次自动/主动请求，首次最早12秒，之后至少30秒；请求失败保持游戏可操作，保留显式失败状态，不冒充AI事件。后续事件只能改变白名单天气/光照、已有NPC的有限行为，并提供最多两个小型选择（精力-2至+3，不修改食物、原目标、知识核实、路径或代码）。玩家可以暂不回应，移动和暂停继续工作。返回过晚或属于旧会话的响应不可应用于新旅程。

事件响应、已选选项、访问区域、游玩时钟与请求次数进入独立旅程v2；v1无损迁移，未来版本保留。已完成动作和选择进入事实性手记。母狐观望玩家，松鼠根据靠近/事件切换挖掘与倾听；环境随前台游玩时钟从白日渐入黄昏，轻风用少量复用叶片表现，不用新粗糙核心美术。AI不负责物理帧模拟或执行脚本。

M3真实联调修正：发现模型会补写未走过的路线，故后续事件改为选择experience_registry.json中的可执行事件原语，双端验证文字与NPC/天气状态一致，选项文本/效果也绑定动作。事件到达即驱动对应NPC/环境，选择只施加注册效果；倾听/稍歇实际短暂停步。AI不自由编造玩家既往行为，手记只写动作、访问与已执行选择。

创作保存补齐（2026-11-27）：真实生成成功立即写入独立本机库，不要求先进入世界；同一世界已有旅程时不覆盖进度。修改愿望仅回填编辑框，明确再次生成新世界并保留原作，不自动发送请求。离线示例可显式保存。在线返回必须有AI来源，不接受离线内容伪装在线结果。
