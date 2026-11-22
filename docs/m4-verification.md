# M4 第2幕验收

2026-11-22。用户授权代为合并后，PR #2、#3、#4、#5依次采用merge提交合入main；最终main为b71b743，codex/m4-act2从该提交创建。松鼠素材v1独立预览已获确认。

## 已运行

PowerShell 5.1 / Godot 4.7.2执行 tools/check.ps1，退出码0。完整实际输出见 [m4-check.txt](m4-check.txt)。

```text
PASS a) JSON 语法（9 个文件，空目录跳过）
PASS b) GDScript 解析（33 个脚本，含工程导入）
PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）
PASS d) 约定目录（8/8）
PASS e) events.json 格式与存档读写一致性（含坏档、非法事件、写入失败）
PASS f) M3 数据格式与第一幕流程（序章、迁移、事件、浆果、气味、触控）
PASS g) M4 数据格式与第二幕分支（选择、存读档、迁移、触控与路线）
PASS 汇总：7/7 检查通过
```

```text
M2_TEST PASS assertions=104
M2_SCENE PASS assertions=10 transition/background/player restore
M3_TEST PASS assertions=50 prologue/migration/events/interaction/scents/multitouch
M4_TEST PASS assertions=100 branches/migration/resume/choice-input/colliders
M1_VERIFY PASS movement/collision/camera/dual-touch/sprint
M4_WINDOWS_CAPTURE PASS
```

M4在主场景模拟第1幕事件到第2幕，分别验证拿走和留下：已有食物5变6/仍为5，标记false/true；六条第1幕事件后依次met_squirrel、smelled_acorn、分支事件、act2_done。两分支都移除松果与其气味。确认选择当次保存act2，结果结束才换act3；中途读档恢复表现而不再次结算。选择按钮失焦后旧手指抬起不确认；选择时玩家停止、挖土和气味继续。写入临时目标受阻时不换幕、不重复加物品，解除阻塞后完成。version2补齐第2幕默认项，旧字段与日志逐项一致；非法进度回退新游戏。原版迁移、序章与移动输入回归通过。

最终路线使用真实物理空间以玩家半径再加8单位、每8单位检查，不经过障碍；长1973.03单位，普通移动约15.41秒。松鼠(430,340)、松果(460,375)，用户确认局部南移，未移动障碍。

## Windows视觉检查

- [松鼠与初次对白](screenshots/m4-windows-squirrel.png)
- [松果气味](screenshots/m4-windows-scent.png)
- [通用选择](screenshots/m4-windows-choice.png)
- [留下后的长对白](screenshots/m4-windows-leave.png)

这些是实际窗口渲染，但测试通过设置玩家位置快速到达场景，不能作为真机连续游玩或性能证据。长对白可完整换行，纸质选择按钮互不重叠。快速测试中母狐尚未离场、第一幕反馈尚未淡出，不是手机自然步行到达的节奏截图。

原定(410,190)松鼠被前景树冠遮挡，已按用户确认南移；最终Windows与Redmi画面都检查了角色和气泡可见性。

## Redmi 实测

Godot 4.7.2 debug APK通过tools/deploy-android.ps1实际导出、安装和启动。设备为Redmi Note 13 Pro，屏幕2712×1220：

```text
List of devices attached
3b170d7d    device
```

两局都从Debug长按重开新游戏，实际通过原生Android触摸摇杆走完第1幕，吃第一颗浆果后继续走到松鼠，没有编辑手机存档或传送。第一局逐句读序章，第二局验证跳过；两局均保留正确心愿与第1幕六条事件。原生MotionEvent测试使用系统SDK/JDK编译的临时助手，已从设备移除，不是游戏依赖。

| 检查 | 实测结果 |
| --- | --- |
| 拿走 | food_count=1，left_acorn_for_squirrel=false，低头抚土，无对白，松果消失 |
| 留下 | food_count=0，left_acorn_for_squirrel=true，出现完整感谢对白，松果消失 |
| 分支完成 | 均act=3、正午、10条事件；最后四条依次met_squirrel/smelled_acorn/分支事件/act2_done |
| 三指交互 | 左侧摇杆、右侧加速持有时第三指打开交互；选择开始清空持有移动，按钮不重叠 |
| 持有双指切后台 | 返回后不自动移动或冲刺；间隔2秒再次后台保存，完整JSON快照相等 |
| 选择界面切后台 | 未确认不会结算，返回仍可看到两项选择并正常选择 |
| 结果表现中冷启动 | 留下后立即force-stop，重启继续感谢对白；仍为第2幕、9条事件，不重复结算 |
| 结果结束后冷启动 | 两分支完成快照均与冷启动读回完全一致，松果不出现、序章不重播、选择不可再次触发 |

存档原始证据见[m4-android-results.json](m4-android-results.json)。这些是从设备直接读取的实际存档。

测试助手曾把单路点展开成两个标量，导致第二局一段导航走偏、未选中选项。该次未计通过；修正助手并返回现场后重新执行，最终逐项断言存档与事件。游戏代码未因该工具问题修改。

## 真机帧率

真实前台时钟采样，持续移动与加速，14次开启嗅视图；不是无头固定帧结果。新增visible_scent_frames区分实际可见气味，choice_frames识别选择界面。

| 采样 | 全部窗口 | 含可见气味窗口 |
| --- | --- | --- |
| 窗口数/时长 | 12 / 120.10秒 | 4 / 40.04秒 |
| 加权平均FPS | 58.71 | 58.24 |
| 窗口FPS范围 | 57.63–59.66 | 57.63–58.52 |
| 最差窗口P95间隔 | 19.76ms | 19.76ms |
| 最慢单帧 | 35.67ms | 34.45ms |
| 实际可见气味帧 | 1097 | 1097 |

全部窗口含6627个加速帧，累计移动约22137单位。原始日志见[m4-performance.log](m4-performance.log)。后段移动离开320单位感知范围，开启嗅视图也不会显示松果路径，因此没有把后段记为可见气味测试。右列是包含可见气味的混合窗口，不能解释为整段气味常开的独立基准。

性能采样期间新增Error/Fatal为0；最终冷启动仍有既有Zygote/ashmem/ContentCatcherManager/FramePredict/AudioTrack/LB系统组件Error，按工具规则完整显示WARN，无Godot/AndroidRuntime错误或Fatal。

## 五张真机截图

- [松鼠与初次对白](screenshots/m4-squirrel.png)
- [金棕松果气味](screenshots/m4-scent.png)
- [纸质选择](screenshots/m4-choice.png)
- [拿走后的无言抚土](screenshots/m4-take.png)
- [留下后的感谢](screenshots/m4-leave.png)

另有[选择界面后台返回](screenshots/m4-choice-resumed.png)和[正午占位](screenshots/m4-leave-noon.png)。截图来自手机，没有合成。检查了纸色、字体、角色/新土可见性、气味方向及右拇指按钮间距；按真实设备坐标验证触摸，实体手指握持舒适度仍需用户本人试玩。

## 差距与未执行项

功能范围按确认方案完成，保留第3幕占位，不实现其内容。没有新增AI、音效、其他NPC、躲藏、主页或背包。既有摇杆、加速行为和嗅持续/冷却未改。

第一局已知路线自动操作从进入上午到正午约29.67秒（含拍图和短等待），不能证明首玩约90秒；探索、阅读与选择节奏仍需真人盲测。未进行Release包、长时间发热/低电量及不同手型测试。帧率接近60但未达到锁定60，最慢单帧35.67ms如实保留。停在M4，不进入下一里程碑。
