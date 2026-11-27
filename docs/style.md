# Android 视觉规范

沿用 [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) 的纸页、水纹和细线。使用低饱和配色与柔和留白。对话气泡、手记页及场景过渡统一使用米黄纸底、深墨线和轻微纸纹。使用自定义控件主题，触控目标至少 44 个逻辑单位。

| 用途 | 色值 |
| --- | --- |
| 米黄纸底 | `#F1E6CE` |
| 苔绿环境 | `#A4AD91` |
| 深青墨线与正文 | `#314C4A` |
| 暖棕角色与互动提示 | `#B77D55` |
| 金黄焦点 | `#D5A44C` |

M0 使用纯米黄底作为空白场景。纸纹、图形美术、控件主题与过渡随对应里程碑制作。

## M1 森林与幼狐

地面为米黄纸色，疏落的纸纤维、落叶与苔草保持低对比。树冠采用不规则的柔和苔绿轮廓，暖棕树干与墨绿细线统一，石头用暖灰绿，溪水用灰青水纹。障碍脚下使用轻柔接地阴影。地图边缘以草丛、树群和细线表达。

幼狐使用原创绘本水彩占位图，圆润身体、蓬松弧形尾巴、浅色耳尖与尾尖、细线轮廓，四向保持一致体型。运动用轻微摆动与纵向起伏，停下保留朝向。显示高度约 100 个逻辑单位，脚下小碰撞体与接地阴影对应。

固定摇杆使用半透明纸底、墨绿细环与暖棕指示，避开屏幕安全区，不添加装饰性标签。超宽屏使用 canvas_items + expand，显示更多横向森林，角色保持比例。

加速按钮沿用纸底与双细环，使用三道暖棕风纹。按下时缩放为 90%，纸底转为较深的米金色，风纹加深。两控件按外缘对齐底部与侧边，横向使用两侧中较大的安全区避让量。尺寸不同，中心高度随各自半径确定。

## M2 五幕环境色调

环境使用 CanvasModulate 统一调色，HUD 保留纸页原色。色值按幕数顺序放入 tuning.json 的 time.tints，time.transition_seconds 默认 1.5 秒，使用柔和的缓入缓出。读档直接恢复目标色调。

| 幕 | 色调 |
| --- | --- |
| 清晨 | #FFF0DC，暖亮 |
| 上午 | #FFF9ED，浅暖 |
| 正午 | #FFFFFF，中性明亮 |
| 黄昏 | #FFD1AA，柔和橙色 |
| 入夜 | #C7DDF9，柔和浅蓝，保留狐狸、树干、石头和岸线可辨认度 |

Debug 切幕按钮使用小型米黄纸底、苔绿细边和深青文字，仅出现在开发包顶部。

## M3 文字、母狐与气味

序章使用米黄纸底、深青正文、居中的窄阅读栏，保留原文与自然换行，文字约0.45秒淡入，玩家点击推进。心愿句采用暖棕强调。气泡用纸色、细苔绿边和柔和圆角，短句约0.4秒淡入，停留3秒，点击可收起。

母狐采用已确认的修长体态与沉稳棕色四向素材，显示高度约130逻辑单位。窝由低矮叶垫和树根弧线构成；浆果用低饱和红橙色，消费后逐颗减少。气味开启时环境轻微降亮度，暖橙红细流表示浆果，冷灰细流表示母狐余味，保持足够留白。

嗅与交互组成右拇指操作区，沿用加速按钮的纸底与细边。嗅按钮使用清晰的「嗅」字，交互条直接显示「吃一颗浆果」。呼吸提示仅作用于尚未使用的嗅按钮，教学文字在首次嗅后消失。

### 狐狸素材记录

文件为 assets/fox/fox_sheet.png，使用内置 ImageGen 生成，透明底四向 2×2 图集。运行时按单元格显示，不调用在线服务。生成提示词如下。

> Use case illustration-story. Production game sprite sheet for an original baby fox in a cozy autumn picture-book top-down 2D game. Four separate full-body poses of the SAME cute chubby baby fox, arranged in a precise equal 2x2 grid on transparent background, each fox fully inside its own quadrant with generous transparent margins. Top left facing DOWN toward viewer, top right facing UP away from viewer, bottom left facing LEFT, bottom right facing RIGHT. Slight elevated 3/4 overhead perspective consistent in all poses, visible small paws standing, rounded plump body, oversized soft rounded head, short muzzle, gentle black bead eyes, fluffy curved bushy tail. Muted warm rusty brown #B77D55, cream cheeks, pale cream EAR TIPS and pale cream TAIL TIP, subtle dark teal #314C4A fine hand-drawn contour. Watercolor/gouache washes with colored-pencil fur detail, hand-painted storybook illustration, organic flowing silhouette, soft and lovable. Each fox is same size, grounded at identical relative point in quadrant, tail fully visible. No scenery, no shadows, no text, no labels, no panel lines, no ground, real alpha transparency. Do not use geometric pieces, polygons, pixel art, 3D, glossy style, clothing, or accessories.


## M4 松鼠、松果与选择

已确认松鼠使用水彩与铅笔纹理，蓬大的棕色尾巴、小体型、略忙碌慌张，四个同向动作关键姿态。初始显示高度72，暖棕、灰棕与奶油胸腹；尾尖不用狐狸的白色标识。松果用金棕细线鳞片，新土用低饱和深棕斑块。挖土粒子与抖叶保持细小、有限、轻柔，不新增音效。

松果气味金棕#B99351，延续原细流和环境轻暗。选项沿用米黄纸底、苔绿边与深青文字，等大、等强调，不暗示道德正确答案。选中后锁定并收起；拿走分支仅动作，留下分支用原文纸质气泡，自适应换行。


## 发现纸条

右上安全区内的一张轻薄纸条，沿用米黄纸底、苔绿细边、深青正文；左侧小号暖棕「发现」标记，右侧显示知识原文。正文20、标记16，宽560，高度随文字换行。顶部92、距右48逻辑单位，避开顶部Debug按钮与下方操作区。不显示可点击外观、不遮挡操作按钮、不拦截输入。淡入0.25秒、停留4秒、淡出0.6秒，多条依次显示且不叠放。

## M6 主页与个人纸页

主页左侧为大字「洄」及slogan，右侧横向世界卡；可玩的幼狐以暖橙细边强调，不可玩的世界用灰绿虚线与「即将到来」，不使用默认灰色控件。顶部右侧个人入口显示统一线条头像和昵称，设置入口相邻；底部知识入口与不可输入的虚线愿望栏留足安全区。所有新增触控目标至少48逻辑单位。

卡片、档案、设置、暂停与确认框统一米黄纸页、苔绿细线和深青文字。四条知识插画只用同一套线条图标；未收集仅显示淡图形与线索，不能透露正文和标题。翻转先收窄再展开，翻页转场约0.6秒，落叶复用不超过8片；极淡水纹不抢正文。页面动画与尺寸进入tuning，森林原操作布局不改变。

## M5 野兔与田鼠洞

野兔沿用幼狐的水彩、铅笔毛发与细墨线；灰棕背、奶油腹、深耳尖，体态较修长，长耳与有力的后腿保持野兔辨识度。四姿态候选v1已获用户确认，高度90由tuning.act3控制；转耳、突然僵住望天、放松有区别，不套用松鼠挖土或狐狸走路摆动。

田鼠洞使用低饱和土棕外沿、深棕内口、苔绿草须；探头只用有圆耳的小头占位，捕获后只留洞口。气味为土黄色#B7A15C，复用细流与固定粒子池，指路分支更明显。狐狸伏下仅压低身体，扑击仅轻跃视觉，不改变碰撞体。野兔对白使用同一纸质气泡，第三幕偏左下避开发现纸条；知识纸条出现时暂隐第三幕入口提示，避免文字重叠。前两幕气泡默认位置不变。

真机检查后，田鼠探头单独使用一个常驻上层绘制节点，避免狐狸站到洞口时完全遮住；等待提示仅在第3幕下移，距加速中心纵向偏移-115，由tuning.act3.hint_offset_y控制，回到前两幕恢复原布局。
