# 素材授权政策（Asset License Policy）

本政策决定一项素材能否被标记为 `approved` 并进入正式游戏。原则只有一条：

> **无法确认授权的素材不得标记为 approved。**

不得以"看起来是公开的""应该是生成的就没事""先用了以后再说"作为授权依据，也不得编造出处、链接或条款。

## 1. 来源类型

| 类型 | 定义 | 典型场景 |
| --- | --- | --- |
| `AI_GENERATED` | 由图像生成模型产出，含提示词 | 角色图集、场景概念 |
| `LICENSED` | 从外部取得的成品素材，附许可证 | 字体、音效、纹理包 |
| `COMMISSIONED` | 委托美术绘制并约定权利 | 定制角色、手绘场景 |
| `MODIFIED` | 在上述基础上二次加工 | 抠图、拼版、调色 |
| `PROCEDURAL` | 由代码运行时绘制，无外部文件 | `paper_glyph.gd`、`forest_visual.gd` |
| `UNKNOWN` | 来源不可追溯 | 历史遗留文件 |

## 2. 商用判定

`commercial_use` 三态：`allowed` / `not_allowed` / `unconfirmed`。

- 只有 `allowed` 才允许 `approved`。
- 产品计划包含付费或广告（见 `docs/design.md` 的发布规划），因此 **NC（非商业）授权一律视为 `not_allowed`**。
- 许可不明、需要署名但无法落实、地区限制、期限已过 → `unconfirmed`。
- `unconfirmed` 的素材可以 `review`，可以在**开发构建**中用于验证，但不得进入发布包；发布前必须清零。

## 3. 证据矩阵（`approved` 的最低证据）

### AI_GENERATED

必须同时具备：

1. 生成工具与版本（如 `built-in image_gen`、`SDXL`、`Midjourney v6`）。
2. **完整原始提示词**（存档于 `assets/**/*.prompt.txt` 或 `asset_studio/生成/<资产号>/prompt.md`）。
3. 生成日期。
4. 该工具当前服务条款中关于**商用**与**输出权利归属**的摘要，以及条款快照链接或文件（存 `asset_studio/来源/<资产号>/`）。
5. 声明未使用他人受版权保护的作品作为输入参考（若使用了风格参考图，须记录该参考图的授权）。

### LICENSED（现成素材）

1. 许可证标识（`CC0-1.0` / `OFL-1.1` / `CC-BY-4.0` / 商业授权合同等）。
2. 来源 URL 或购买凭证。
3. 许可证全文副本（`asset_studio/来源/<资产号>/license.txt`）。
4. 署名要求（若有）及其在产品内的落实位置。
5. 允许的使用范围（商用、修改、再分发、期限、地域）。

### COMMISSIONED（委托）

1. 委托合同或书面确认，明确**著作权归属**与**商用范围**。
2. 交付物清单与分层源文件。
3. 是否允许二次修改与衍生。

### MODIFIED

1. 上游素材的授权证据（同上）。
2. 修改说明（做了什么：裁切/抠图/配色/拼版）。
3. 若修改涉及他人素材的实质表达，需重新评估是否构成衍生作品。

### PROCEDURAL

1. 代码位置与生成函数。
2. 无外部素材依赖的声明。
（此类不占素材库编号，仅在目录中以 `source_type=PROCEDURAL` 登记参考项，如程序绘制的图标。）

## 4. 禁用清单（无论授权如何）

1. 搜索引擎/社交媒体/图库截图，无水印但无授权。
2. 含他人商标、知名 IP 角色外观、赛事标识。
3. 真实人物肖像（含可识别面部）。
4. 以"仅个人使用""学习用途"授权的素材用于产品。
5. 需要署名但产品内无处署名的素材（除非另行落实署名页）。
6. 来源不可追溯的历史文件（只能作为 `review` 的遗留项，不得新增）。

## 5. 审核与留存

每次版权审核产出 `asset_studio/评论/<资产号>-license.md`，至少包含：

```
资产编号：
审核人：            （人类审核者或具名流程）
审核日期：
来源类型：
证据清单：          逐条列出上面第 3 节要求的文件路径
商用结论：          allowed / not_allowed / unconfirmed
风险与限制：
```

`docs/ASSET_CATALOG.json` 中的 `license`、`license_scope`、`commercial_use` 必须与该记录一致；`tools/asset_lookup.ps1 -Validate` 会拒绝 `approved` 且 `commercial_use != allowed` 的条目。

## 6. 既有素材现状（必须补齐）

2026-11-24 盘点结论：仓库现有 5 项视觉素材**均无授权证据**，但已在游戏中运行。处理方式：

| 资产 | 现状 | 状态 | 待办 |
| --- | --- | --- | --- |
| `HUI-FOX-CHAR-0001` 幼狐图集 | 有提示词（`docs/style.md`），无工具条款快照 | `review` + `legacy_in_use` | 补工具/版本/日期与商用条款摘要 |
| `HUI-FOX-CHAR-0002` 母狐图集 | 有提示词文件，缺工具行 | `review` + `legacy_in_use` | 同上 |
| `HUI-SHARED-BIO-0001` 松鼠图集 | 有提示词文件 | `review` + `legacy_in_use` | 同上 |
| `HUI-SHARED-BIO-0002` 野兔图集 | 有提示词 + `Tool: built-in image_gen` | `review` + `legacy_in_use` | 补条款快照即可 |
| `HUI-SHARED-UI-0001` 应用图标 | 仅 `DECISIONS.md` 一句记录 | `review` + `legacy_in_use` | 记录生成方式或重制为 512×512 |

`legacy_in_use` 是**一次性豁免标记**，含义是"已在正式场景中运行的历史素材，授权待补"。它不授予新素材任何例外；新素材出现 `legacy_in_use` 一律视为违规。

## 7. 与内容真实性的边界

素材授权不等于内容正确。生态知识条目（`data/facts.json`）的真实性与出处由另一套流程管理（`source` / `verified`），**素材审核不得修改、推断或代填知识出处**。四条未核实知识的 `verified=false` 状态与素材无关，任何素材工作都不得改动它们。
