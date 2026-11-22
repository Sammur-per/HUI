# M3 第1幕验收

2026-11-22，PowerShell 5.1、Godot 4.7.2 标准版、Redmi Note 13 Pro（2712×1220），Android debug。仅实现序章和清晨窝边；第2幕为可行走占位。

## 自动检查

实际运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1`，退出码0。完整输出见 [m3-check.txt](m3-check.txt)。

```text
PASS a) JSON 语法（8 个文件，空目录跳过）
PASS b) GDScript 解析（27 个脚本，含工程导入）
PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）
PASS d) 约定目录（8/8）
PASS e) events.json 格式与存档读写一致性（含坏档、非法事件、写入失败）
PASS f) M3 数据格式与第一幕流程（序章、迁移、事件、浆果、气味、触控）
PASS 汇总：6/6 检查通过
```

```text
M2_TEST PASS assertions=104
M2_SCENE PASS assertions=10 transition/background/player restore
M3_TEST PASS assertions=50 prologue/migration/events/interaction/scents/multitouch
M1_VERIFY PASS movement/collision/camera/dual-touch/sprint
```

M3检查覆盖：十句文案与心愿、当前句存读档、完成后不重播、对话与实际离场事件、固定48粒子/冷却/无新增节点、第三指不抢占、界面不重叠、3颗有限浆果/饱腹上限/防连击、事件顺序、版本1迁移、Debug长按与跳过。气味路径长2053.32，按实际物理空间每8单位检测玩家半径再加8单位余量，不经过树干、石头或水体。约16秒普通移动可走完路线；不强制等待或阻止抄近路。

## Redmi 实际流程

`tools/deploy-android.ps1` 实际检查、导出、安装和启动成功。截图直接取自设备，没有后期合成。设备查询：

```text
List of devices attached
3b170d7d    device
```

先长按Debug重开，逐句阅读并点击；第4句切后台，存档 intro_index=3，返回仍显示「母亲说，冬天来之前，你得学会自己找食物。」。完成后实际左手摇杆靠近母狐，气泡出现，约3.4秒后母狐开始移动；点击嗅，沿暖色路线用原生触摸输入走到浆果，点击食用，自动过渡上午并显示「（第二幕待续）」。

第一颗后的实际存档为 act=2、satiety=78、food_count=0、berries_remaining=2，wish精确包含两条原文。实际事件顺序：

```text
prologue_done → met_mother → mother_left → smelled_berry → ate_first_berry → act1_done
```

另一次重开验证跳过序章，同样写入真实完成事件与心愿。用原生多点MotionEvent保持左侧摇杆、右侧加速，同时第三指点击嗅与交互，控件未抢占；吃第一颗换幕成功。后两颗真实食用各写 ate_berry，最终 satiety=94、berries_remaining=0、8条事件，交互按钮消失，丛上无果。

持有摇杆与加速时切后台，回来不再自动移动或冲刺；间隔2秒再次切后台，完整JSON快照相等。force-stop冷启动后幕数、位置、心愿、浆果数量与日志相等，不重播序章、不补回浆果。最终手机停在第2幕占位，Debug长按可重开。

## 性能

使用系统SDK/JDK编译的临时原生触屏助手注入真实Android多指输入；助手仅用于测试，已从设备清理，不是游戏依赖。每10秒使用真实时钟帧间隔记录 HUI_PERF。采样期间持续摇杆移动与加速，23次开启气味，包含树群、边缘和碰撞。没有用固定帧无头结果替代性能。

| 项目 | 结果 |
| --- | --- |
| 连续前台采样 | 19个窗口，190.16秒，11261帧 |
| 加权平均FPS | 59.22 |
| 各窗口FPS范围 | 58.30–59.77 |
| 最差窗口P95帧间隔 | 20.47ms |
| 最慢单帧 | 34.03ms |
| 气味开启帧 | 7766帧 |
| 加速开启帧 | 10927帧 |
| 碰撞帧 | 275帧 |

原始采样见 [m3-performance.log](m3-performance.log)。所有窗口均包含部分气味帧，FPS是混合窗口结果，不能解释为独立纯气味渲染基准。此次采样新增 Error/Fatal 为0；导出后初启仍有既有 Zygote/ashmem/ContentCatcherManager/FramePredict/AudioTrack/LB 系统组件 Error，部署完整显示为WARN，没有 Godot/AndroidRuntime 错误或Fatal。

## 截图与视觉检查

- [序章](screenshots/m3-prologue.png)：米黄纸底、玩家控制翻句、右上角跳过。
- [母狐对白](screenshots/m3-dialogue.png)：母幼体态区别、纸色气泡、没有图集裁切残影。
- [气味视图](screenshots/m3-scent.png)：环境轻微变暗、暖色浆果路径与灰冷母狐路径可辨。
- [吃第一颗浆果](screenshots/m3-berry.png)：可见剩余2颗、反馈文字、第2幕占位及右拇指控件间距。
- [Windows实际渲染](screenshots/m3-windows.png)。

对照style.md检查文字、纸色、线条与低饱和色。嗅按钮中心距加速中心约154逻辑单位；交互条在嗅左侧，两者不重叠，未遮挡中央角色、浆果或岸线。操作区域已通过设备实际坐标触摸验证；不同手型的握持舒适度仍需用户本人试玩判断。

## 差距、未完成与风险

第1幕确定性流程已完成。第一轮修正了穿过树干的气味段与母狐图集行高造成的残影，最终代码已重新导出验证。地图未缩小，未增加AI、其他NPC、背包或其他幕；加速仍不消耗资源。

本轮没有进行Release包、长时间发热/低电量、实体手指主观舒适度或首次玩家的盲测。正常路线约16秒，但首次探索与整幕阅读节奏仍需真人试玩，不能用自动化走线认定一定需要约1分钟。温暖气味使用较轻的对比度，手机强光下可读性待后续现场试玩调参。停在M3，不进入下一里程碑。
