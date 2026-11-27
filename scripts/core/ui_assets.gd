extends RefCounted
class_name UIAssets

## 统一 UI 素材入口。约定：文件存在就用文件，不存在就回退到代码绘制的矢量图标，
## 因此插画师把素材按文件名丢进目录即可替换，不需要改任何页面逻辑。
##
## 目录（res://assets/ui/）：
##   icons/       导航与操作图标   64x64   透明底，统一 1.6px 线宽，四周留 8px
##   avatars/     旅人头像         128x128 透明底，圆形安全区内构图
##   textures/    纸纹/水纹等叠加  256x256 可平铺，透明底
##   illustrations/ 空状态/插画     按需，建议 4:3 或 16:9
##   transitions/ 洄纹等过渡素材    1024x1024 透明底，中心对齐

const ROOT := "res://assets/ui/"

static func icon(name: String) -> Texture2D:
	return _load("icons/" + name + ".png")

static func avatar(name: String) -> Texture2D:
	return _load("avatars/" + name + ".png")

static func texture(name: String) -> Texture2D:
	return _load("textures/" + name + ".png")

static func illustration(name: String) -> Texture2D:
	return _load("illustrations/" + name + ".png")

static func transition(name: String) -> Texture2D:
	return _load("transitions/" + name + ".png")

static func _load(relative: String) -> Texture2D:
	var path := ROOT + relative
	if not ResourceLoader.exists(path):
		return null
	var loaded: Variant = load(path)
	return loaded if loaded is Texture2D else null
