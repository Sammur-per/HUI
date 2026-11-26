# 序章与导航配乐

2026-11-26，基于动态星盘f9ce805，分支codex/prologue-navigation-music。仅接入用户提供的两首配乐，不改变序章/页面布局。

| 资源 | 使用范围 | 来源 | 处理 |
| --- | --- | --- | --- |
| assets/audio/music/prologue.ogg | 序章与万物星盘 | 序章配乐.flac，240秒 | 保留0～238.2秒，剪去尾部大部分静音 |
| assets/audio/music/navigation.ogg | 入洄后的五页导航 | 导航页主题曲.flac，249.12秒 | 保留0～247.3秒，剪去尾部大部分静音 |

两首原始响度均约-14.3 LUFS，统一降低5dB作为背景音乐；保留主体，不把第一首硬裁为47秒。文件首尾分别作150ms/350ms淡化以减少循环接点突变，48kHz立体声Ogg Vorbis q5，合计8,662,289字节。原D盘FLAC不覆盖，来源SHA256和参数见assets/audio/music/provenance.json。没有增加授权声明或新依赖，使用本机既有ffmpeg。

MusicService为常驻Autoload，两个AudioStreamPlayer、HuiMusic独立总线（发送到Master）、1.8秒交叉淡化。序章跳幕/跳过到星盘不重播；真正进入导航后才换第二首。导航页面之间不重播。进入具体世界淡出，返回导航从保存的位置续播。失焦/后台暂停播放器和淡化，回前台恢复；复用ProfileService现有总音量，未新增设置或修改存档结构。

导入资源loop=false不影响运行：服务复制Ogg资源并为运行时副本开启loop。没有每帧加载文件，不依赖网络。退出时清理Tween并停止播放器、释放流。无设备的Dummy音频后端不创建解码器，避免无头快速退出时未消费的解码队列持有Ogg资源；有设备的实际播放独立验证。

verify_music.gd在Windows真实WASAPI驱动下22项断言PASS，检查实际入洄切曲、双声部交叉淡化、旧声部停止、相同请求不重播、后台暂停恢复、Master音量路由、静音与续播及两首曲目的真实末端循环。AudioEffectCapture在Master内部取得非静音PCM，保存build/music-qa/actual-transition.wav；这是实际引擎混音，不是离线拼接两首音乐。捕获位置在总音量推子前。

完整tools/check.ps1为13/13。未重复星盘角度/游戏移动探针。导航夹具退出仍出现前轮已在旧版复现的2个RefCounted警告；最终配乐专项没有Ogg资源未释放错误。未连接Android真机，未执行或绕过Release门禁，知识事实核实状态不变。

涉及脚本：scripts/core/music_service.gd、scripts/ui/current_world_entrance.gd、scripts/ui/ui_shell.gd、tools/verify_music.gd；配置：project.godot（Autoload）、export_presets.cfg（显式包含服务与Ogg资源）。

音乐开关：序章、星盘和导航右下角常驻52px圆形音符按钮，静音显示斜线；点击有短提示。仅静音HuiMusic，不影响其他声音，跨曲目保持状态，并独立保存至user://music.cfg；具体游戏中隐藏按钮避免遮挡操控。开/关截图已实际检查。
