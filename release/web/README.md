# 洄 HUI · 公网试玩源码

[进入游戏](https://play.nian-ai.cn/) · 发布目录 `forest-tour-v1` · Godot 4.7.2 Compatibility，单线程 WebAssembly。

## 从哪里读起

- 正式入口为 `scenes/app.tscn`，主页与五栏导航位于 `scripts/ui/app_shell.gd` 和 `scripts/ui/master_navigation.gd`。
- 连续森林、初觉、星光知识卡在 `scenes/fox_world/seven/`。区域存档由 `scripts/core/fox_world/seven/` 管理。
- 水滴创生、知微和洄归分别位于 `scenes/genesis/`、`scenes/zhiwei/`、`scenes/return_life/`。公网创生提供已收录的水滴体验。
- `export_presets.cfg` 定义导出资源和手机横屏入口。[SHA256SUMS](SHA256SUMS) 用于核验线上发布文件。

## 本地运行与复建

在本目录运行以下命令。准备 Python 3.11+、Godot 4.7.2 标准版及对应 Web 导出模板。

1. 执行 `python prepare_assets.py` 可复用仓库已有且哈希一致的素材。其余素材由持有授权工程的开发者执行 `python prepare_assets.py "<完整素材工程根目录>"` 补齐。脚本逐项校验 [1096 个资源文件](asset-sha256.json)，缺项会返回失败。源图和音频的公开再分发许可独立于在线试玩。
2. 执行 `godot --headless --editor --path . --import`，首次建立缓存若报告全局字体尚未导入，在导入完成后重跑确认。用编辑器打开这里的 `project.godot`，按 F5 运行。
3. 创建 `dist/`，执行 `godot --headless --path . --export-release "HUI Web" dist/index.html`。用 HTTP 服务访问该目录。源码仓库省略构建产物、用户存档与服务端凭据。

## 上一版导航性能核查

在桌面 Chrome 的 SwiftShader 软件渲染环境，以 1280 × 720 横屏触控模拟，从公网分别打开前后两个版本。对导航、切栏和森林入口各采集约 4.5 秒浏览器动画回调间隔，并检查实际森林启动信号。关闭了隐藏星盘的逐帧更新和遮盖背景的重绘，切场前先呈现遮罩。进入森林仍有长帧，手机 GPU 帧率待真机测量。

本地 RTX 4050、1280 × 720，Godot 导航连续 240 个实际渲染帧的中位间隔为 16.67 ms，P95 为 17.17 ms，最长为 17.94 ms。独立源码副本补齐资源后已重新导出 Web。
