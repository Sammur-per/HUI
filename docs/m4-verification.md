# M4 检查点（尚未完成验收）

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

候选路线使用真实物理空间以玩家半径再加8单位、每8单位检查，不经过障碍；原候选长2123.86单位，普通移动约16.59秒。

## Windows视觉检查

- [松鼠与初次对白](screenshots/m4-windows-squirrel.png)
- [松果气味](screenshots/m4-windows-scent.png)
- [通用选择](screenshots/m4-windows-choice.png)
- [留下后的长对白](screenshots/m4-windows-leave.png)

这些是实际窗口渲染，但测试通过设置玩家位置快速到达场景，不能作为真机连续游玩或性能证据。长对白可完整换行，纸质选择按钮互不重叠。快速测试中母狐尚未离场、第一幕反馈尚未淡出，不是手机自然步行到达的节奏截图。

发现原定(410,190)松鼠会被前景树冠遮挡，已向用户提出局部南移建议，尚待回复；障碍不改，点位调整后须重新检查路线与实际画面。

## 尚未执行

Android导出部署、新游戏连玩两幕、两个真机分支、双指/后台恢复、5张手机截图和真实FPS采样尚未执行，正在等待用户确认手机操作时间。无头固定帧与Windows截图不代替这些验收。新增visible_scent_frames计数用于区分实际有气味可见和仅开启视图，choice_frames用于识别选择界面窗口。

M4尚未验收完成，不进入第3幕内容或下一个里程碑。
