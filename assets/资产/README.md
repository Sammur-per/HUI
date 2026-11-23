# assets/资产 · 运行时素材库

这里是**已经被批准、可以进入游戏**的素材。Godot 会扫描本目录并导入其中的图片/音频/字体。

## 与既有目录的关系

仓库中已存在历史路径 `assets/fox/`、`assets/squirrel/`、`assets/hare/` 与 `assets/icon.png`。它们被代码字面引用（`fox_visual.gd`、`scripted_mother.gd`、`squirrel_visual.gd`、`hare_visual.gd`、`project.godot`、`export_presets.cfg`），并且 `assets/资产/狐狸/` 与本目录存在分类交集。

规则：

1. **既有路径为只读历史路径**：不移动、不改名、不覆盖。
2. **新素材一律进 `assets/资产/<类目>/`**，并在 `docs/ASSET_CATALOG.json` 登记。
3. 迁移既有素材到新分类属于独立改造期，必须同步修改代码引用、`export_presets.cfg` 清单与目录，并重跑 `tools/check.ps1` 与真机验收。

## 类目

| 类目 | 内容 |
| --- | --- |
| `图书馆/` | 索引、参考图、缩略图（不直接进场景） |
| `角色/` | 玩家与可交互 NPC |
| `生物/` | 非角色动物（松鼠、野兔、田鼠等） |
| `植物/` | 植被、树冠、草叶 |
| `环境/` | 地形、水面、场景元素 |
| `对象/` | 道具（浆果、松果、窝） |
| `纹理/` | 纸纹、水纹、材质 |
| `效果/` | 粒子、光效、转场元素 |
| `UI/` | 控件、图标、装饰 |
| `音频/` | 音效与音乐 |
| `字体/` | 字体文件（须有可商用授权） |
| `世界/` | 世界专属风格包 |
| `狐狸/` | 幼狐世界专属素材 |
| `常见/` | 跨世界共用素材 |

## 入库前自检

- [ ] 状态为 `approved`，且 `commercial_use = allowed`
- [ ] `docs/ASSET_CATALOG.json` 已登记完整字段
- [ ] 命名符合 `docs/ASSET_GUIDELINES.md` 第 7 节
- [ ] 透明 PNG、真 alpha、无白边、无文字标签
- [ ] 若需进 APK：已同步 `export_presets.cfg` 的 `export_files`
- [ ] `tools/check.ps1` 通过，并在场景中截图确认
