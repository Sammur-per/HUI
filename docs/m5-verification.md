# M5 第3幕「正午·溪边」验证记录

2026-11-22，Godot 4.7.2 标准版、Windows 11 / PowerShell 5.1、Redmi Note 13 Pro（3b170d7d，2712×1220）。PR7经授权合并后，从main cfd9a18建立codex/m5-creek，PR8延续素材检查点。本次只做第三幕，第四幕仅占位。

## 实现与范围

复用DialogueBubble、InteractionController、ScentView、ChoicePanel、DiscoveryNote和SaveService。新增Act3Data/Act3Director、四阶段VoleHunt、已确认的HareVisual及VoleHole。等待3秒、扑击窗口1.2秒，移动取消；错过无惩罚且可无限重试。捕获食物+1、饱腹+16且不超过100，立即保存。两种洞位与气味强度按松鼠选择切换，均在溪水西侧，无需过溪。

野兔转耳、每12秒后僵住望天约3秒，再放松；靠近可作一次选择，选择期间仍能移动，走远收起未确认项。听取使用用户原台词，不听不造事件。捕获且（已选择或捕获后主动离区）才进入第四幕，听取分支等对白结束。存档version5只补act_progress第三幕四字段，无新顶层字段，v1–4不补造事件或发现。两条新知识原文、source「待核对」、verified=false。

玩家、摇杆和加速脚本未修改；全部原tuning分组与8891204逐项JSON值比较一致。嗅的时长、冷却与捕获手指行为不变；ScentView仅增加默认1.0的来源强度。真机修正了狐狸挡住探头的问题，用一个常驻上层节点；仅第三幕提示下移，离开第三幕恢复旧布局。

## 自动检查

PowerShell 5.1实际运行tools/check.ps1，退出码0；[完整输出](evidence/m5/check.txt)：

```text
PASS a) JSON 语法（11 个文件，空目录跳过）
PASS b) GDScript 解析（42 个脚本，含工程导入）
PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）
PASS d) 约定目录（8/8）
PASS e) events.json 格式与存档读写一致性（含坏档、非法事件、写入失败）
PASS f) M3 数据格式与第一幕流程（序章、迁移、事件、浆果、气味、触控）
PASS g) M4 数据格式与第二幕分支（选择、存读档、迁移、触控与路线）
WARN facts.json fox_scent：未核对（待核对）
WARN facts.json squirrel_cache：未核对（待核对）
WARN facts.json hare_eyes：未核对（待核对）
WARN facts.json fox_hearing：未核对（待核对）
PASS h) 发现知识（格式、去重、存档迁移、纸条排队与输入）
PASS i) M5 数据格式与第三幕（捕猎时序、重试、四分支、存档迁移与路线）
PASS 汇总：9/9 检查通过
```

最终专项结果：

```text
M5_TEST PASS assertions=222 timing/retry/four-branches/variants/save/migration/input/colliders
M1_VERIFY PASS movement/collision/camera/dual-touch/sprint
M5_WINDOWS_PREVIEW PASS actual main scene captures=6 (staged visual review only)
```

[专项原始日志](evidence/m5/headless.txt)、[M1回归](evidence/m5/m1-regression.txt)。覆盖等待与窗口边界、大帧跨越、移动取消/Shift单独按住不取消、Space/E分派、重试、四组合、食物/饱腹、分支事件顺序、捕获先于选择、读档不重复、未完对白恢复、旧档迁移与写入失败。路线用真实碰撞体加8单位余量采样；不是用坐标假装完成真机流程。Windows截图为主场景分阶段视觉检查，未算入手机分支通过。

## 真机结果

先通过tools/deploy-android.ps1实际检查、导出、安装和启动，再以原生多点触摸操作。每个有效组合都重新长按Debug开新游戏，经历第1、2幕后到第3幕；第一组逐句读序章，后续组跳过序章。没有通过修改手机存档或Debug跳幕来代替完整路线。

| 组合 | 最终幕 | 食物数 | 留松果标记 | 听野兔标记 | 证据 |
| --- | --- | --- | --- | --- | --- |
| 留下 × 听 | 4 | 1 | true | true | [c1](evidence/m5/c1-complete.json) |
| 留下 × 不听 | 4 | 1 | true | false | [c2](evidence/m5/c2-complete.json) |
| 拿走 × 听 | 4 | 2 | false | true | [c3](evidence/m5/c3-complete.json) |
| 拿走 × 不听 | 4 | 2 | false | false | [c4](evidence/m5/c4-complete.json) |

每组vole_caught/hare_choice_done/hare_dialogue_done均为true，饱腹94（70+第一颗浆果8+田鼠16），caught_vole与act3_done各一次；仅听取分支有talked_to_hare事件。发现依次包含前两幕知识和hare_eyes/fox_hearing。第一组在探头与提示视觉修正前完成，其余三组使用最终视觉修正版，规则不变。

摇杆/加速/嗅独立手指持续操作通过，气味有实际可见帧且角色有位移。伏下后移动取消、错过窗口不扣资源、等待中切后台后恢复为未伏下、再次等待可捕获。后台复测与连续前台性能采样分开。窗口截图与成功捕获使用两次独立尝试，避免截图耗时吃掉窗口。

冷启动等待实际HUI_READY后核对[前](evidence/m5/before-cold.json)/[后](evidence/m5/after-cold.json)完整快照一致；序章、选择、知识纸条和捕猎不重播。手机保持第四幕可行走占位。最大倍率1.6向溪水冲刺1.8秒，被挡在(1937.973,788.911)，[位置证据](evidence/m5/water-collision.json)。返回前台后曾发送反向移动，但没有可靠位移证据，本轮不将「水岸脱离」计为真机通过；M1无头碰撞回归通过。

最初两次第二组合自动化的幕数与预期不符，原因未确定，结果作废；重新从新游戏逐段断言存档后完成四组合。另有几次窗口截图错过时机，只算作重试测试。首次冷启动截图仍为引擎启动页，作废并在等待5秒后重拍。未把这些命令退出0当作验收成功。

adb devices实际输出：

```text
List of devices attached
3b170d7d device
```

[最终部署日志](evidence/m5/deploy.txt)与[当前进程Error日志](evidence/m5/app-errors.txt)保留系统Zygote、ashmem、ContentCatcherManager、FramePredict、AudioTrack、LB的Error，按既有规则记WARN；未见Godot脚本错误、AndroidRuntime错误或Fatal。[设备Godot日志](evidence/m5/godot-device-log.txt)记录实际换幕、选择、捕获与冷启动。APK位于忽略的build/hui-debug.apk，SHA256：40B2E7E923E6E6A4D424A7D87F146F1BA828EA87859AB189214FF792186C0A79。

## 性能与限制

连续前台六轮摇杆+加速+嗅，使用真实墙钟帧间隔。以BEGIN/END标记圈定，剔除跨越起点的不完整首窗口，保留5个完整窗口；无后台切换，不混入静止等待帧率。

| 有效秒数 | 帧数 | 加权平均fps | 10秒窗口fps范围 | P95范围 | 最慢帧 | 实际可见气味帧 | 加速帧 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 50.07 | 2907 | 58.06 | 57.61–58.30 | 19.65–20.29ms | 32.59ms | 1771 | 2469 |

[统计](evidence/m5/performance.json)、[原始标记与日志](evidence/m5/performance-log.txt)。平均接近60，但没有稳定达到60fps，保留为性能差距；无头固定60帧不作为手机性能证明。未做Release、其他机型、长时热稳定性或真人盲玩。约1.5分钟的首玩节奏仍需真人验证，脚本熟路连玩不代表该时长。知识出处仍待人工核对。本次不实现第四幕、AI或新操作。

## 实际手机截图

野兔望天：

![野兔警惕](screenshots/m5-device-hare-alert.png)

田鼠气味（近洞；[远洞](screenshots/m5-device-far-vole-scent.png)）：

![田鼠气味](screenshots/m5-device-vole-scent.png)

伏下：

![伏下](screenshots/m5-device-crouch.png)

扑击窗口与可见探头：

![扑](screenshots/m5-device-pounce.png)

选择与发现纸条互不遮挡：

![选择](screenshots/m5-device-choice-spaced.png)

结果：[留下×听](screenshots/m5-device-left-listen-result.png)、[留下×不听](screenshots/m5-device-left-skip-result.png)、[拿走×听](screenshots/m5-device-take-listen-result.png)、[拿走×不听](screenshots/m5-device-take-skip-result.png)。[冷启动恢复](screenshots/m5-device-cold-restored.png)。
