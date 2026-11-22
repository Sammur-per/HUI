# M2 验证记录

2026-11-22，Windows PowerShell 5.1、Godot 4.7.2 标准版、Redmi Note 13 Pro（3b170d7d）。

## 检查与无头测试

[check.ps1 实际输出](verification/m2-check.txt) 为 5/5 PASS，包含 3 个 JSON 文件、15 个 GDScript、主场景启动、约定目录、events.json 结构和 M2 持久化/场景接线测试。

[无头实际输出](verification/m2-headless.txt) 为 M2_TEST PASS assertions=104，以及 M2_SCENE PASS assertions=10。覆盖以下内容。

- 白名单结构、ID 格式与去重校验。
- 14 个约定字段、合法初始状态、高精度数值和整数/浮点输入规范化。
- 模拟母狐、气味和浆果事件，保存、读回、比较完整状态与日志顺序，验证快照无法反向改写状态。
- 越界、类型错误、缺失/未知字段、非有限数值、非法 ID、幕数与时间不一致的拒绝。
- 损坏 JSON、未知版本、错误结构保留诊断文件并回退新游戏。
- 通过阻塞临时写入目标模拟写入失败，确认旧档未被改变，再次保存成功。
- 模拟主档轮换中断，从上一份已提交备份恢复；重入保存、加载、新游戏与清除均被拒绝。
- 清除主档、备份、临时档后不自动重建旧进度。
- F2 切幕、Tween 中间色、目标色、快速切幕保留最新目标。
- 场景在后台保存前同步玩家位置；读档恢复位置、字段和目标色调。

预期坏档、非法事件和写入失败测试输出 WARNING，整体退出码为 0。另临时加入语法错误 GDScript，确认更新后的工程上下文检查返回 1，清理后重跑通过。M1 的移动、碰撞、相机、双指与加速回归也通过。

## Redmi 实测

通过 deploy-android.ps1 导出、覆盖安装、启动最终 Debug 包。顶部小按钮循环切换五幕，每次读取应用私有 save.json 确认 act/time_of_day，再等待 2 秒（超过配置的 1.5 秒过渡）截取实际屏幕。调试切幕不插入剧情事件，五个存档的 event_log 均为空。

| 幕 | 时间 | 默认色值 | 真机截图 |
| --- | --- | --- | --- |
| 1 | 清晨 | #FFF0DC | [清晨](screenshots/m2-act-1-dawn.png) |
| 2 | 上午 | #FFF9ED | [上午](screenshots/m2-act-2-morning.png) |
| 3 | 正午 | #FFFFFF | [正午](screenshots/m2-act-3-noon.png) |
| 4 | 黄昏 | #FFD1AA | [黄昏](screenshots/m2-act-4-dusk.png) |
| 5 | 入夜 | #C7DDF9 | [入夜](screenshots/m2-act-5-night.png) |

逐张检查纸底、狐狸、树干与水岸。入夜使用浅蓝，保留可辨轮廓，HUD 保持纸色。色调和过渡时长均可在 data/tuning.json 修改。

第 5 幕通过原生触摸摇杆移动后触发 HOME。读取后台保存的完整 JSON，恢复前台后逐字比较一致。再 force-stop 并冷启动，完整 JSON 仍一致。运行日志确认 HUI_SAVE loaded act=5 position=(1376.531,709.8906) events=0。恢复画面见 [读档后的入夜](screenshots/m2-restored-night.png)，结果摘要见 [真机验证](verification/m2-phone.txt)。

测试中手机同时使用和方向变化曾导致坐标失配。协调约一分钟保持游戏前台后完成最终测试，手机旋转设置最终为原值 lock 0。

## 范围、差距与未执行项

Android 调试采用已授权的小按钮后备方案，桌面采用 F1–F5。Release 分支由 OS.is_debug_build 门禁控制，不创建按钮、不接受调试快捷键，尚未导出 Release 包实测。存档中断与写入失败采用可重复的故障注入，真实断电未测试。室内物理屏幕亮度下的主观可读性仍需队员复核，本轮确认的是 Redmi 截图中的色调和轮廓。

系统组件仍产生 Zygote、ashmem、ContentCatcherManager、FramePredict、AudioTrack、SurfaceSyncGroup 等 Error 记录，部署完整输出并标 WARN；最终启动与重启日志无 Godot/AndroidRuntime 错误或 Fatal。本轮未重跑五分钟性能采样。

互动、NPC、AI、剧情自动推进与主页菜单留待后续里程碑。M2 提供数据和接口，生产场景未模拟或伪造剧情事件。
