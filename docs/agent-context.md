# 洄 HUI 项目上下文

事实来源为仓库现有 docs/design.md、docs/style.md、docs/DESIGN_SYSTEM.md、docs/PROGRESS.md 和 docs/DECISIONS.md。存在差异时先检查最新进度及用户决定。

玩家是秋末森林的幼狐，心愿为「天黑之前，带一点吃的回去」。目标平台为 Android 横屏，Godot 4.7 标准版、GDScript、2D 俯视角，五幕推进。确定性规则维护状态，AI 仅通过服务端代理提供受校验的内容，密钥保存在服务端。

视觉采用米黄纸底、苔绿环境、深青墨线、暖棕角色和金黄焦点，水纹与书页统一。沿用已有原创狐狸素材。

主入口为 scenes/app.tscn（M6 主页外壳）。森林世界入口为 scenes/main.tscn，由 data/worlds.json 的 entry_scene 指定。WorldState、SaveService 与 ProfileService 是 Autoload，游戏数据位于 data。现有 M1–M5 规则与存档迁移应保留。

本次独立测试入口为 scenes/agent_smoke.tscn。包含四向幼狐、移动动画、地面和边界、石头碰撞、摄像机、浆果交互、靠近提示及结果 UI。它展示工程工具能力。测试场景的拾取状态仅存在内存。

Windows 工具入口
- tools/hui-agent.ps1 Check 运行既有完整检查。
- tools/hui-agent.ps1 Run 打开测试场景，WASD 或方向键移动，E 拾取。
- tools/hui-agent.ps1 Verify 执行输入、碰撞和交互检查。
- tools/hui-agent.ps1 Capture 执行真实渲染检查并输出 build/agent-smoke.png。
- tools/screenshot-windows.ps1 截取既有主场景。
- tools/config.local.ps1 保存本机 Godot 路径，已被 Git 忽略。

Agent 的文件修改、引擎场景操作、桌面交互、图像理解分别验收。图像理解依赖实际配置的模型支持图片。CLI 成功和 PNG 文件生成不能替代视觉审阅。

## 存档与清除相关工具
- tools/verify_clear.gd 用真实磁盘验证清除事务、失败回滚、未来版本保护与重启后状态，是 check.ps1 第 k 项。
- scripts/core/storage_tx.gd 提供暂存式事务原语（stage / restore / commit / recover）。