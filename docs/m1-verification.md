# M1 / M1.1 验证记录

日期为 2026-11-22。使用 Windows PowerShell 5.1、Godot 4.7.2 标准版、Redmi Note 13 Pro（3b170d7d），Android debug 包通过 deploy-android.ps1 实际导出、安装、启动和截图。目标为 60fps。

## 自动检查

```text
PASS a) JSON 语法（2 个文件，空目录跳过）
PASS b) GDScript 解析（8 个脚本，含工程导入）
PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）
PASS d) 约定目录（8/8）
PASS 汇总：4/4 检查通过
```

verify_m1.gd 返回 M1_VERIFY PASS movement/collision/camera/dual-touch/sprint。验证主场景中的 WASD、松手停止、四向、普通及冲刺对角归一化、Shift 加速与恢复、树/石头/水岸最大速度阻挡、贴边滑动、四边碰撞、相机边界、摇杆死区、两控件各自捕获手指、右手释放保留左手、左手中断清除加速以及失焦归零。键盘与合成触控测试使用实际 InputEvent 类型；合成触控以视口逻辑坐标送入控件。

## Redmi 原生输入与性能

普通移动通过 adb 原生 DOWN/MOVE/UP 操作摇杆。双指加速使用已安装 SDK/JDK 编译的临时测试工具，经 Android InputManager 注入包含 pointer 0/1 的原生 MotionEvent，进入正常触控处理入口。临时工具位于本机 build，未打入游戏包。日志确认 HUI_SPRINT active=true joystick_finger=0 sprint_finger=1，右手松开后 active=false，左手仍为 finger 0。

两轮均循环右、上、左、下，覆盖地图边缘、树群和水岸。碰撞帧表示当帧报告滑动碰撞，允许重复计数。按真实时钟帧间隔采样，每约 10 秒一个窗口。加速轮每段按住约 8.5 秒，右手先松开，保留左手约 0.7 秒后松开。帧率统计来自前台移动采样，后台切换单独测试。

| 指标 | 普通移动 | 双指加速 |
| --- | --- | --- |
| 有效采样时间 | 300.46 秒 | 340.49 秒 |
| 十秒窗口数 | 30 | 34 |
| 平均 FPS（总帧数/总时长） | 59.98 | 59.99 |
| 最低窗口 FPS | 59.99 | 59.97 |
| 最差窗口 P95 帧间隔 | 17.34 ms | 17.58 ms |
| 最大帧间隔 | 20.53 ms | 38.65 ms |
| 有移动的窗口数 | 30 | 34 |
| 碰撞帧数 | 5603 | 9513 |
| 加速状态帧数 | 不适用 | 16286 |

总时长由每窗口输出的两位小数相加，平均值与单窗口最低值可能有约 0.01fps 的舍入差异。加速轮出现 38.65ms 帧间隔峰值，平均帧率稳定接近目标。原始窗口与状态日志见 [普通移动](verification/m1-phone-perf.log) 和 [双指加速](verification/m11-phone-perf.log)。

## 后台与视觉

在原生双指仍按住时触发 HOME，再恢复活动。随后两个完整十秒窗口均记录 distance=0、sprint_frames=0，按钮恢复松开外观，未卡在加速或移动状态。后台切换本身不纳入前台移动帧率统计，最终采样器在焦点和暂停/恢复通知时重置窗口。

最终包再次验证后台恢复后，首个窗口为 58.83fps、最大帧间隔 171.66ms，位移和加速帧数均为 0。该恢复瞬间的帧间隔峰值单独记录，未计入上表的持续前台移动采样。

- [Windows 运行截图](screenshots/windows-20261122-130229.png)
- [Redmi 初始场景与双控件](screenshots/android-20261122-131727.png)
- [原生双指按压反馈](screenshots/m11-android-sprint-pressed.png)
- [后台恢复后松开状态](screenshots/m11-android-resumed.png)
- [循环加速后的地图边缘](screenshots/m11-android-after-sampling.png)

已检查米黄纸底、低饱和树石水面、浅色耳尖与尾尖、四向圆润狐狸、按钮按压颜色/大小变化、超宽横屏铺满、地图边缘无露白。

## 范围与风险

M1 与 M1.1 保持探索和移动范围，后续互动对象、NPC、气味视图挂载点为空。AI、互动和切场尚未验证。加速是否影响警觉/饱腹已记入 design.md 待决定节。

本机部署仍有 Zygote、ashmem、ContentCatcherManager、FramePredict、AudioTrack 等系统组件 Error 日志，脚本完整输出并标 WARN。成功版本未发现 Godot 或 AndroidRuntime 错误、Fatal。M0 的首次启动着色器问题仍保留历史风险记录。性能结果仅覆盖本机这一台 Redmi 的 debug 包，人工长时间手感试玩仍需队员复核。

## M1.1 布局微调

2026-11-22 仅调整布局和参数。加速按钮直径 96→120（+25%），对应圆形触控直径也是 120，超过 56 逻辑像素。joystick.margin 从 36 调至 88，sprint.sprint_button_margin 从 64 调至 88。先以较大旧边距 64 对齐，再统一内移 24。两侧使用同一个较大安全区避让量，按外缘镜像，底部外缘齐平，尺寸不同使中心高度相差 16 逻辑像素。

check.ps1 4/4 PASS，verify_m1 的动态坐标双指与加速回归 PASS。已通过 deploy-android.ps1 实际安装并截图。中央狐狸、主要通行空间和右侧水岸保持可见，半透明控件覆盖少量角落树冠，需由队员继续复核拇指舒适度。系统组件 Error 继续作为 WARN 展示，未发现引擎或致命异常。本次未重跑五分钟性能采样。

所有调参在 data/tuning.json，布局代码仅将左右安全区避让统一为较大值。[Redmi 调整后截图](screenshots/android-20261122-133143.png)
