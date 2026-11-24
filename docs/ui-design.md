# 洄 HUI · 界面设计（唯一依据）

> 状态：U1 已落地（外壳/路由/过渡/设计系统/五个页面骨架）。U2—U5 见文末进度表。
> 所有数值来自 `data/ui_theme.json`，所有文案来自 `data/ui_text.json`，所有入口状态来自 `data/ui_features.json`。

## 1. 页面地图

```
AppShell（常驻，scenes/ui_shell.tscn / scripts/ui/ui_shell.gd）
├─ NavRail（左，96px，常驻；进入世界时隐藏）
├─ PageHost（右，五页预实例化，切换只做 visible/process 开关）
│  ├─ 世界 world      hero 继续卡 + 横向货架
│  ├─ 创作 create     愿望输入外观 + 示例 + 我的创作（ComingSoon）
│  ├─ 图鉴 codex      按世界网格，已发现/剪影
│  ├─ 手记 journal    目录式列表 / 空状态
│  └─ 我的 profile    档案 + 统计 + 设置/关于入口
├─ SheetHost（半页弹层 / 右侧抽屉）
├─ Toast
├─ HuiTransition（洄 回旋水纹，ENTER/RESUME/EXIT/RETURN）
└─ PerfOverlay（关于页连点版本号 5 次开启）
```

## 2. 导航规则

- 五个导航页：`world / create / codex / journal / profile`；切换不调用 `change_scene`。
- `UIRouter`（Autoload）持有路由栈：`go(page)` 入栈，`handle_back()` 弹栈。
- Android 返回键：先关弹层 → 再退上一页 → 再回「世界」→ 在「世界」二次确认退出 → 游戏中打开暂停半页。
- 过渡中再次导航：打断当前补间、直达目标（不排队）。
- 状态为 `preview / soon` 的入口不跳空白页，统一进 ComingSoon 组件。

## 3. 设计令牌（data/ui_theme.json）

| 类 | 值 |
| --- | --- |
| 纸 / 浅纸 / 深纸 / 选中 | `#F3E9D2` / `#FAF5E9` / `#EADFC4` / `#D5D9BC` |
| 墨 / 辅助墨 | `#3B4A3F` / `#697266` |
| 苔 / 水 / 朱 / 矿物紫 | `#8A9B6E` / `#5E9A97` / `#D9823B` / `#A99BBE` |
| 圆角 | 8 / 12 / 16 / 28(胶囊) |
| 间距 | 8 的倍数；页面边距 28；导航栏 96；触控 ≥48 |
| 字号 | 页面标题 34 / 世界标题 28 / 区块 20 / 正文 16 / 辅助 13 / 最小 12 |

朱色只用于主按钮与进度条。

## 4. 过渡规范（服务端可调）

| 场景 | 时长 | 方式 |
| --- | --- | --- |
| 导航页切换 | 220ms | 淡入 + 横移 12px，导航栏不动 |
| 半页弹出/关闭 | 280ms | 自底部升起；抽屉自右侧滑入 |
| 按钮按下 | 80ms | 缩放到 0.97，同帧反馈 |
| 列表入场 | 30ms/项，最多 6 项 | 淡入 |
| 进入世界 | 320ms 封面 + 450ms 洄纹 | 后台线程加载，动画与加载并行 |
| RETURN 洄归 | 1800–2400ms | 水纹由外向内收拢回中心水滴 |

禁止：翻页、卷页、翻转、弹跳、着色器动画。

## 5. 组件

`PaperButton`（主/次/文字，UIKit.button）、`PaperCard`（UIKit.card）、`Chip`、`ProgressBar`、`Sheet`（`scripts/ui/ui_sheet.gd`）、`Toast`、`EmptyState`、`ComingSoon`、`KnowledgeCard`（U3）、`NavRailItem`（`scripts/ui/ui_nav_rail.gd`，矢量线性图标）。

## 6. 新增一个页面的步骤

1. 在 `scripts/ui/ui_pages.gd` 增加一个 `extends UIPage` 的类，实现 `build()`。
2. 在 `ui_shell.gd::_build_pages()` 的 `specs` 里加一行。
3. `data/ui_features.json` 加/改状态；`data/ui_text.json` 加文案。
4. `tools/check.ps1` 的 UI 校验会自动覆盖 theme/features/profile 结构。

## 7. 洄归仪式（所有世界共用）

旅程真实完成时进入 `HuiTransition.Mode.RETURN`：水纹由外向内收拢，落在中心水滴上，随后显示：

> 洄归
>
> 你回到了自己的世界。
> 而世界，在你眼中已不再相同。

主按钮：「翻阅这段生命的手记」。普通退出不得触发 RETURN。

## 8. 进度

| 阶段 | 状态 |
| --- | --- |
| U1 外壳/路由/过渡/设计系统/五页骨架/性能浮层 | 已实现，待接入主场景 |
| U2 世界页数据驱动（data/worlds）+ 货架 + 详情抽屉 + 进入过渡 | 未开始 |
| U3 图鉴/知识卡片/两层存档 | 未开始 |
| U4 我的/设置/关于/暂停/手记/创作 | 未开始 |
| U5 自检、真机、截图、文档收尾 | 未开始 |

## 进度（2026-11-24 更新）

| 阶段 | 状态 |
| --- | --- |
| U1 外壳/路由/过渡/设计系统/五页骨架/性能浮层 | 完成，已切主场景 |
| U2 世界目录 + 货架 + 详情抽屉 + 进入过渡 | 完成 |
| U3 图鉴分组 + 知识卡片两页签 + 两层存档沿用 | 完成（界面侧） |
| U4 我的/设置/关于/暂停/手记/创作/洄归仪式壳 | 完成 |
| U5 自检、截图、真机、性能、文档收尾 | 进行中：截图 16 张已出，真机待做 |
## 9. UI 素材目录（assets/ui/）

| 目录 | 用途 | 尺寸 | 要求 |
| --- | --- | --- | --- |
| `icons/` | 导航与操作图标 | 64×64 | 透明底、统一 1.6px 线宽、四周留 8px |
| `avatars/` | 旅人头像（paw/leaf/ripple/acorn/moon/star） | 128×128 | 透明底、圆形安全区 |
| `textures/` | 纸纹 / 水纹叠加 | 256×256 | 可平铺、透明底 |
| `illustrations/` | 空状态与插画 | 按需 | 4:3 或 16:9，透明底 |
| `transitions/` | 洄纹等过渡素材 | 1024×1024 | 透明底、中心对齐 |

代码读取入口 `scripts/core/ui_assets.gd`（`UIAssets.icon/avatar/texture/illustration/transition`）；
**文件存在就用文件，不存在回退到代码绘制的矢量图标**，所以插画师按文件名放进来即可替换，页面逻辑不用改。

## 10. 性能与内存预算（桌面 1280×720）

| 指标 | 实测 |
| --- | --- |
| 冷启动到首帧 | 2452 ms（首次运行含着色器编译，二次 1.5s 内） |
| 首页内存 | 57.5 MB（UI 前基线 31.8 MB，UI 增量约 26 MB） |
| 连续切页 100 次 | 57.6 MB、对象数 2185 → **无增长** |
| 抽屉开关 40 次（含 30 帧静置） | 58.3 MB、对象 2219（+34 ≈ 0.85/次，待收敛） |
| 卡片页签切换 | 58.9 MB、对象 2235 |

真机（Redmi Note 13 Pro）：静置 40–45 s **60.00 fps**，p95 = 最慢帧 = 16.67 ms，电池 27.2 °C。