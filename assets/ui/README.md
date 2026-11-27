# assets/ui/ · 界面素材目录

放置规则见 `scripts/core/ui_assets.gd` 顶部注释。要点：

| 目录 | 用途 | 尺寸 | 要求 |
| --- | --- | --- | --- |
| `icons/` | 导航与操作图标 | 64×64 | 透明底、统一 1.6px 线宽、四周留 8px |
| `avatars/` | 旅人头像（paw/leaf/ripple/acorn/moon/star） | 128×128 | 透明底，圆形安全区内构图 |
| `textures/` | 纸纹、水纹叠加 | 256×256 | 可平铺、透明底 |
| `illustrations/` | 空状态与插画 | 按需 | 建议 4:3 或 16:9，透明底 |
| `transitions/` | 洄纹等过渡素材 | 1024×1024 | 透明底、中心对齐 |

**替换方式**：按文件名放进来即可，页面无需改代码（`UIAssets.icon("world")` 等读取，缺文件时自动回退到代码绘制的矢量图标）。

命名：全小写、连字符分隔，例如 `icon-world.png` 不含前缀时用 `world.png`；同名不要带版本号。