# 素材生产流程（Asset Pipeline）

从需求到游戏画面的唯一合法路径。任何素材进入正式场景前必须走完本流程。

## 1. 四种状态

| 状态 | 含义 | 允许位置 |
| --- | --- | --- |
| `incoming` | 已进站，尚未登记或尚未处理 | `asset_studio/进站/` |
| `review` | 已加工，等待视觉审核与版权审核 | `asset_studio/处理/`、`asset_studio/评论/` |
| `approved` | 双审通过，可被场景引用 | `assets/资产/<类目>/` 或经批准的既有路径 |
| `rejected` | 弃用或审核未通过 | `asset_studio/已拒绝/` |

**只有 `approved` 素材可以进入正式游戏场景。** 既有历史素材暂为 `review` 且 `legacy_in_use=true`（见《素材授权政策》第 6 节），不得据此新增例外。

状态只允许单向流转：`incoming → review → approved | rejected`。已 `approved` 的素材若被替换，新版本走完整流程，旧版本在目录中标记 `replaced_by` 并保留文件（不删除）。

## 2. 目录职责

```
asset_studio/              ← 工作台，.gdignore 让 Godot 跳过
  进站/    incoming：合作方交付、下载原件、AI 原始输出
  生成/    AI 生成会话：提示词、参数、种子、原始产物
  来源/    授权与出处证据：license 文本、截图、链接存档、分层源文件
  处理/    加工中间件：裁切、抠图、调色、图集拼版工程
  评论/    审核记录：视觉评审截图、版权结论、修改意见
  已拒绝/  rejected 素材与其原因
  记录/    catalog 快照、盘点报告、批次日志

assets/资产/             ← 运行时库（Godot 会导入）
  图书馆/ 角色/ 生物/ 植物/ 环境/ 对象/ 纹理/ 效果/ UI/ 音频/ 字体/ 世界/ 狐狸/ 常见/
```

类目含义：`图书馆`=索引与参考、`角色`=玩家/NPC、`生物`=非角色动物、`植物`=植被、`环境`=地形与场景元素、`对象`=道具、`纹理`=纸纹/水纹/材质、`效果`=粒子与特效、`UI`=控件与图标、`音频`=音效音乐、`字体`=字体文件、`世界`=世界专属风格包、`狐狸`=幼狐世界专属、`常见`=跨世界共用。

**既有扁平路径** `assets/fox|squirrel|hare` 与 `assets/icon.png` 为运行时历史路径，被代码字面引用并列入导出清单，**本期不迁移**。新素材一律进 `assets/资产/`；迁移须作为独立一期同步修改代码、`export_presets.cfg` 与目录。

## 3. 八步流程

| 步 | 动作 | 产出 | 通过条件 |
| --- | --- | --- | --- |
| 1 | **需求分析** | 需求单（世界、类目、用途、尺寸、风格 profile、截止） | 能回答"缺什么、给谁用、什么规格" |
| 2 | **检索现有素材** | 检索结果 | 先跑 `tools/asset_lookup.ps1`；已有可用素材时不得重复生成 |
| 3 | **生成或获取** | 原始文件进 `asset_studio/进站/` 或 `生成/` | 有完整提示词/来源链接；无第三方版权风险 |
| 4 | **加工处理** | 中间件进 `处理/`，成品待入库 | 符合视觉规范第 3–7 节 |
| 5 | **视觉审核** | `评论/<资产号>-visual.md` + 实机截图 | 对照 style profile 与既有画面 |
| 6 | **版权审核** | `评论/<资产号>-license.md` + 证据 | 满足《素材授权政策》第 3 节证据矩阵 |
| 7 | **入库** | 文件进 `assets/资产/`，登记 `docs/ASSET_CATALOG.json` | 编号唯一、字段完整、状态 approved |
| 8 | **Godot 导入与画面验收** | 引擎导入 + 场景截图 | `tools/check.ps1` 通过；截图人工检查 |

第 5、6 步任一不通过 → 状态置 `rejected` 或退回 `review` 继续修改。

## 4. 资产编号与命名

- 编号：`HUI-<WORLD|SHARED|PROC>-<CATEGORY>-<NNNN>`，例如 `HUI-FOX-CHAR-0001`、`HUI-SHARED-UI-0003`。`PROC` 专用于代码绘制、没有外部文件的参考项（`source_type=PROCEDURAL`）。
- 编号一次分配、永不复用；`rejected` 的编号保留作废。
- 运行时文件见《视觉规范》第 7 节的命名规则；中文名与说明写在目录 JSON 里。

## 5. 目录登记字段（`docs/ASSET_CATALOG.json`）

每项正式素材必须包含：`id`、`name`、`category`、`tags`、`source_type`、`path`、`format`、`dimensions`、`tool`、`source_url`、`prompt_file`、`license`、`license_scope`、`commercial_use`、`revisions`、`version`、`status`、`used_by`、`notes`。

字段口径：

- `source_type`：`AI_GENERATED` / `LICENSED` / `COMMISSIONED` / `MODIFIED` / `PROCEDURAL` / `UNKNOWN`。
- `license`：许可证标识（如 `CC0-1.0`、`OFL-1.1`、`project-original`、`unknown`）。
- `commercial_use`：`allowed` / `not_allowed` / `unconfirmed`。
- `used_by`：引用该素材的 `res://` 场景与脚本，必须与代码实际引用一致。
- `revisions`：`{version, date, change}` 数组，追加式。

## 6. Godot 导入与验收

1. 素材放入 `assets/资产/...` 后运行一次导入：`tools/check.ps1` 会先做 `--editor --import`。
2. 若素材需要在 APK 中可用，必须同步 `export_presets.cfg` 的 `export_files`（清单式导出，漏项会导致真机缺资源）。
3. 场景引用使用字面 `res://` 路径，不使用动态拼接（现仓约定）。
4. 画面验收：真机或图形模式截图 + 人工读图；`docs/ASSET_GUIDELINES.md` 第 3–7 节逐条对照。
5. 每次增删素材后重跑 `tools/check.ps1`（当前 11/11）与相关幕的回归。

## 7. 检索与校验

```powershell
# 按标签/名称/编号检索
powershell -NoProfile -File tools/asset_lookup.ps1 -Query 狐狸

# 按状态与类目过滤
powershell -NoProfile -File tools/asset_lookup.ps1 -Status review -Category 角色

# 校验目录：编号唯一、文件存在、状态合法、approved 必须有授权
powershell -NoProfile -File tools/asset_lookup.ps1 -Validate
```

`-Validate` 是"未确认授权不得 approved"的机器检查：任何 `status=approved` 且 `commercial_use != allowed` 的条目都会报错并返回非零退出码。

## 8. 版本与弃用

- 同名素材变更 → `version` 递增（语义化：内容重画 = major，尺寸/裁切调整 = minor，压缩/微调 = patch），`revisions` 追加，旧文件保留到 `asset_studio/已拒绝/` 或带版本后缀并存。
- 弃用素材不得直接删除：状态改 `rejected`，`notes` 写明原因与替代资产编号。
- 目录文件本身版本化于 Git；每批次结束在 `asset_studio/记录/` 留一份批次日志。
