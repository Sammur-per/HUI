# HUI Asset Studio（洄素材工坊）

素材的**接收入口、加工车间与审核档案**。这里的一切都还不是游戏资源：Godot 通过 `asset_studio/.gdignore` 忽略整个目录，因此原始文件、分层源件、审核截图都不会被导入导出。

正式素材的终点是 `assets/资产/<类目>/`，登记在 `docs/ASSET_CATALOG.json`。

## 目录

| 目录 | 用途 | 对应状态 |
| --- | --- | --- |
| `进站/` | 合作方交付、下载原件、AI 原始输出 | `incoming` |
| `生成/` | AI 生成会话：提示词、参数、种子、多次尝试 | `incoming` |
| `来源/` | 授权与出处证据：license 文本、链接存档、购买凭证、分层源文件 | — |
| `处理/` | 加工中间件：裁切、抠图、调色、图集拼版工程 | `review` |
| `评论/` | 视觉评审截图与版权审核结论（`<资产号>-visual.md`、`<资产号>-license.md`） | `review` |
| `已拒绝/` | 未通过或弃用的素材与原因 | `rejected` |
| `记录/` | 盘点报告、批次日志、目录快照 | — |

约定：

1. 每个候选素材在处理阶段就建立自己的子目录 `处理/<资产号>/`，避免同名文件互相覆盖。
2. 任何进入 `已拒绝/` 的文件都保留原件，不做删除。
3. `来源/` 中的授权证据与 `docs/ASSET_CATALOG.json` 的 `license` 字段必须一致。

## 规则速查

- 未确认授权的素材不得标记 `approved`。
- 只有 `approved` 才能进正式场景。
- 素材编号 `HUI-<WORLD|SHARED>-<CATEGORY>-<NNNN>`，一次分配、永不复用。
- 先检索再生成：`tools/asset_lookup.ps1 -Query <关键词>`。
- 检索不到就先写需求（`docs/ASSET_CATALOG.json` 的 `requests`），不要直接生成。
- 既有素材 `assets/fox|squirrel|hare`、`assets/icon.png` 为运行时历史路径，**不移动、不改名、不覆盖**。

完整规范：`docs/ASSET_GUIDELINES.md`（视觉）、`docs/ASSET_PIPELINE.md`（流程）、`docs/ASSET_LICENSE_POLICY.md`（授权）。
