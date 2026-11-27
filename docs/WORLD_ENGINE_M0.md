# HUI World Engine · M0真实审查（2026-11-27）

当前工程：work/HUI-prologue；Godot4.7.2、Windows本机、GDScript、Android横屏。稳定基线c2ed28e，回退标签hui-before-world-engine-c2ed28e，独立分支feature/hui-world-engine。保留用户工作区生成的历史.import/UID，不清理或提交无关内容。按关闭autocrlf的内容diff核对，开始核心开发前无其他已跟踪源码差异。README.md、backend目录不存在，server/与scripts/ai/为空，不按旧文档臆测存在AI代理。

## 已完成和可复用

配乐及图标已完成：双声部交叉淡化、独立静音、偏好、循环；此前WASAPI22项与13/13通过。M0重跑完整check.ps1仍13/13。序章、动态三环、最新5页导航、暂停/保存返回、角色四向素材、摇杆、碰撞、镜头、气味、前三幕互动、坏档/备份/未来版本保护、收藏和已有手记读取都可复用。

本轮实际加载了scenes/main.tscn，得到HUI_READY并截图m0-forest.png。它是固定狐狸模板，实际章节控制器只有Act1/2/3；WorldState有5幕字段不代表后两幕已做完。ProfileService已有手记校验/读取，但现有测试明确注释“没有生产API创建手记”。AI世界生成、通用运行器、动态AI事件、真实经历到新手记写入，均需开发。事实库仍有人工待核对条目，正式包门禁不能绕过。

## 首轮开源筛选

候选固定到下列提交。下载了README、许可证和选定源码做静态审查，未执行任何第三方安装脚本。具体文件和快照保留work/world-engine-research。下表“参考/不采用”都不代表完成Godot4.7或Android集成验证；本轮无第三方插件进入产品，因此不会宣称它们Windows/Android实测兼容。后续确需集成才做一次隔离导出验证。

| 项目 | 固定提交/最近推送 | 许可证 | 本轮决定与原因 |
| --- | --- | --- | --- |
| [Ali0600/rpg-template](https://github.com/Ali0600/rpg-template) | `2c3aacd5b7` / 2026-11-13 | 未确认根项目许可证 | 不采用源码/素材：根项目缺明确许可证；内含依赖许可证不能替代整个仓库授权。 |
| [bitbrain/beehave](https://github.com/bitbrain/beehave) | `fe589153fa` / 2026-09-20 | MIT | 架构参考：4.5+原生GDScript行为树；首个闭环保留轻量规则，不先引入行为树调试器。 |
| [bitwes/Gut](https://github.com/bitwes/Gut) | `cf45f66870` / 2026-08-18 | MIT（嵌套许可证已读取） | 不采用本轮：README标示4.7对应9.7.1，MIT在addons/gut/LICENSE.md；已有SceneTree门禁继续复用。 |
| [Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp) | `1209744fad` / 2026-04-16 | MIT | 不采用：现有Windows CLI/日志/录制已可用；不新增MCP进程与权限。 |
| [gaea-godot/gaea](https://github.com/gaea-godot/gaea) | `79461f6491` / 2026-10-18 | MIT | 架构参考：4.4程序化图；首轮预制块+确定性验证更省集成时间。 |
| [gdquest-demos/godot-open-rpg](https://github.com/gdquest-demos/godot-open-rpg) | `d59f2f71bc` / 2026-10-13 | MIT | 架构参考：场景/状态组织；回合战斗非狐狸体验，外部素材另有许可证，不整体导入。 |
| [htdt/godogen](https://github.com/htdt/godogen) | `07eaa1d11e` / 2026-11-21 | MIT | 架构参考；验证了Codex技能格式和项目.agents/skills安装方式。engine-guide中部分建议与本机实测/现有门禁冲突，不整包安装；asset-gen涉及其他付费API与额外GPU依赖，暂不采用。 |
| [i-am-neon/infinit](https://github.com/i-am-neon/infinit) | `f5dfcd1bf5` / 2026-09-20 | MIT | 架构参考：结构化GM、手记、持久状态；仓库已归档，不作为运行依赖。 |
| [nathanhoad/godot_dialogue_manager](https://github.com/nathanhoad/godot_dialogue_manager) | `25ec764587` / 2026-11-25 | MIT | 架构参考，后续对话复杂时再单独验证；首轮复用现有TextSequence和ChoicePanel。 |
| [ramokz/phantom-camera](https://github.com/ramokz/phantom-camera) | `7945af6b16` / 2026-11-22 | MIT | 不采用：现有Camera2D平滑与边界已够用，避免不必要摄像机替换。 |
| [YGYOOO/WorldX](https://github.com/YGYOOO/WorldX) | `edb4976de5` / 2026-10-14 | MIT | 架构参考：生成规划/事件驱动/记忆。Web+Node22/24+SQLite，与Godot安卓不直接兼容。 |
| [Godot Shaders](https://godotshaders.com/) | 社区素材站，非统一版本仓库 | 必须逐条审核，不能整站视为单一授权 | 当前不采用，不为已有画面增加Shader；需要具体效果时再审源码与单项许可证。 |

没有直接集成或复制候选运行时代码。Godogen确有engine-guide与asset-gen两项Skill，README明确支持Codex、项目级.agents/skills；本轮验证为源码/格式与工作流审查，未伪称已经完成Codex宿主加载测试。asset-gen的额外付费服务不属于用户仅针对DeepSeek的费用授权。

## 推荐路线与WorldSpec初稿

保留现有工程，以受限模板装配开始。WorldSpec v1：版本、稳定id、对象/类别/控制模式、模板、身份/心愿、地图区域与连接、可达位置、实体与动作、状态资源、白名单规则/事件、知识引用、有限目标与返归条件、美术/音乐资产id及生成来源。服务端与Godot分别校验；允许有限默认值修复，不修复非法动作/路径/不可达目标。AI只生成数据，不生成可执行脚本。

M1：Python标准库轻代理（DeepSeek官方API、受限JSON、最多一次结构修复重试、缓存、进度、错误），Godot请求器/WorldSpec验证与受限资产注册。M2：复用狐狸美术/操控和场景，形成一个真正可结束的短体验，以实际事件生成手记并保存/重新进入。既有旅程存档保持隔离，不能拿预制文本冒充实时AI结果。之后才扩展NPC动态、人类与物件操作模式。

费用已获用户授权（2026-11-26聊天：DeepSeek文本无上限）。仍做节流、缓存和有限重试。已建立本机隐藏输入脚本；密钥DPAPI加密保存在当前Windows账户LOCALAPPDATA/HUI/credentials，不进入客户端或仓库。当前尚未确认用户输入完成，因此尚无真实DeepSeek生成验收，不宣称AI已接通。模型/接口以[官方文档](https://api-docs.deepseek.com/quick_start/pricing/)为准，当前优先deepseek-flash与JSON输出；记录实际usage，不凭空报账单。

## 时间、风险与接下来修改

11/27先完成M1与狐狸短闭环；11/28～30扩展动态事件、记录和创作；12/1～2有素材条件下做人类/物件模板；12/3～4真机集成、艺术与门禁，12/5保留提交缓冲。这是待实际验证调整的排期，不是交付保证。首个端到端迭代估计1～2个开发日；完整1.0取决于素材、三人分工和真机可用性。任意身份、任意玩法都实时生成不能在一周内不加约束地承诺。

主要风险：后两幕未完成；AI代理与生成链路空缺；人类/物件高质量核心素材未核验；事实未人工审核；Android持续运行和发布材料未完成。首轮研究不到三小时上限即转核心实现，不安装工具链阻塞开发。

下一步实际模块：server/、scripts/ai/、WorldSpec验证、模板适配运行器、真实事件记录/手记写入、创生页入口；只对ForestWorld与AppShell增加必要接缝。已有视觉、音频、主导航和存档安全规则不重写。
