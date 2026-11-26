# 生命之洄 · 实现与复看

2026-11-26，独立分支 `codex/prologue-life-cycle`，从当前 UI 整合版 efd548c 延续。主场景仍为 world_entrance.tscn；life_prologue.gd 是它的临时子节点，结束后仅释放序章，不重载星盘。

七幕为 7+7+7+7+7+7+5 秒。星辰、水线、时间轨迹、年轮、回归水纹与三环由 Godot 绘制；人物、银杏叶、飞鸟、古树为独立透明插画，其他万物使用既有生成插画的独立区域。文字全部由既有中文宋体渲染。纸底沿用当前星盘实际 #F1E6CE。

元素持续运动并跨幕存续：星点移到人物起笔位置，人物与细线下降入河；叶片向左逆行，水面短线向右；叶片位置引出飞鸟与古树；万物先疏密浮现，再向圆轨道和水纹中心收拢；椭圆水纹抬升为正圆，原星盘同实例显现。三环以正反方向轨迹标记呈现转动；既有 66 原图仍完整保留，不硬切成旋转贴片。

## 首播与交互

- 首次启动自动播放；轻触空白处进入下一幕，350ms 连点保护；右上「跳过」。Android 返回在序章内视为跳过，不退出程序。
- 自然结束或主动跳过后，写入独立 user://prologue.cfg；后续启动直接进入原星盘。没有写入旅程、收藏或知识文件。
- 前后台切换暂停/恢复时间轴。横屏采用统一等比舞台，圆环不分别缩放横纵轴。
- 结尾复用原 art 与 EnterMedallion。序章期间禁用入口，结束才开放，避免提前切页。修复原按钮禁用状态的默认灰色方块。
- 正常 F5 启动。复看可在 world_entrance.tscn 根节点启用导出属性 force_prologue，验看后关闭；不必删除存档。也可执行下述隔离验证脚本。

## 验证入口

使用本机 Godot 4.7.2，用户目录应指向仓库 build 下独立 APPDATA/LOCALAPPDATA。build/.gdignore 排除缓存和截图被导入器扫描。不要并行使用同一用户缓存目录。

```powershell
& $Godot --path . --script tools/verify_prologue.gd
& $Godot --path . --fixed-fps 24 --write-movie build/prologue-full.avi --script tools/record_prologue.gd -- --movie
.\tools\check.ps1
```

verify_prologue 输出七幕与七处转场截图，并检查持续时间、触控跳幕、跳过、观看状态、再次启动、入口阻止提前进入、三种宽高比等比缩放和星盘实例/位置/尺寸不变。全部使用独立测试偏好文件。record_prologue 的电影模式是引擎逐帧录制，视频只作交付预览，游戏不读取视频。

## 已知范围

本轮为 Windows OpenGL 实际渲染和桌面流程验证，不代表 Android 真机触控、性能或音频验收。没有添加音频，当前保持安静。万物中的机械代表使用卫星与相机，并未另行绘制时钟。参考图商业权属未独立核验；新素材生成提示词与来源见 assets/ui/prologue/provenance.json。未修改知识事实核实状态，未执行或绕过 Release 门禁。
