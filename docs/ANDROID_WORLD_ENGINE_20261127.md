# Android 最新开发版验收 · 2026-11-27

设备：Redmi 2312DRA50C / Adreno710，横屏2712×1220。应用名「洄」，包名org.hui.demo；versionCode=2，versionName=1.0.0-dev.20261127。采用Debug覆盖安装，没有卸载或清除数据，不属于正式Release发布。

## 真实执行结果

- 安装前备份现有files数据至build/device-before-world-engine-20261127.tar，325632字节、95项。备份仅保存在本机，未提交Git。
- 部署门禁14/14通过。修复Windows PowerShell5.1递归进入生成shader缓存长路径造成的检查失败；改为进入目录前排除生成目录，未减少源脚本检查或绕过Release门禁。
- 匹配Godot4.7.2导出并覆盖安装；AndroidManifest已包含INTERNET权限，APK检查未包含.dpapi/.env/私有配置或服务端缓存。
- 实际点击星盘入洄、进入最新导航与创作页，原第4幕旅程继续显示。
- 在手机输入测试愿望，手机经ADB reverse tcp:8788连接Windows本机DeepSeek代理，真实生成一只狐狸世界并立即保存，再实际进入场景（source=ai、4个实体）。
- 实际摇杆输入，角色由[315,420]移动至约[378.95,420.63]；暂停、保存返回、继续旅程通过，v2数据保留。
- 手机请求并收到真实后续事件「窝边的目光」，点击「停下倾听」后保存返回，事件记录保留。
- 原files/save.json与安装前备份的SHA256逐字节一致。未通过测试改动原第4幕旅程。
- 本次应用日志未出现Godot脚本错误、引擎ERROR或AndroidRuntime致命错误；系统ContentCatcher、AudioTrack等Error行已保留，未当作日志全部无错。

## 使用边界

AI仍依赖这台Windows电脑上运行server/world_server.py，并保持USB调试连接/ADB端口映射。关闭服务或断开USB后仍可体验明确标识的离线示例，现有已保存世界也能进入；不将本机代理视为线上服务。密钥始终只在电脑端读取。部署脚本在非Release且本机服务可用时会自动恢复该USB桥接。

未完成：Android完整目标闭环触控、音频听感、专门180秒连续压力测试、全平台视觉验收、线上部署、完整多身份世界。当前正式Release知识来源门禁仍保留，未改知识核实状态。本次main整合是用户授权的开发版源码整合。
