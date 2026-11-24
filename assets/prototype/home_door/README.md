# assets/prototype/ · 原型素材（非正式）

此目录存放**原型验证用**的临时素材。它们不属于素材库（`assets/资产/`），未经过正式视觉与版权双审，**不得**被当作最终游戏素材。

| 文件 | 说明 | 生成方式 |
| --- | --- | --- |
| `home_door/door_ring_ink_1024.png` | M7 主页原型的墨环 + 环内微缩景观 | `tools/home_door_build.gd`（程序绘制，alpha 通过双背景解算） |
| `home_door/door_inner_light_512.png` | 环内暖光 | 同上（逐像素径向衰减） |
| `home_door/paper_texture_512.png` | 纸纤维叠加 | 复制自素材工坊预览 `HUI-SHARED-TEX-0001` |
| `home_door/ripple_texture_512.png` | 水纹叠加 | 复制自素材工坊预览 `HUI-SHARED-TEX-0002` |

替换为最终美术时的要求（见 `docs/HOME_DOOR_PROTOTYPE.md`）：

- 画布 1024×1024，透明底，环外留白 ≥120px；
- 缺口位于右上（约 60°），环宽占画布 72%；
- 环内景观占下半部，唯一暖色为小狐狸；
- 保留同样的文件名即可直接替换，无需改代码。

正式素材必须走 `docs/ASSET_PIPELINE.md` 的八步流程并登记到 `docs/ASSET_CATALOG.json`。
