# 洄 HUI · M1 与 M2 首个生命体验闭环

日期：2026-11-27。Windows 本机 Godot 4.7.2；feature/hui-world-engine。不是 HUI 1.0 全部完成报告。

## 实际交付

- DeepSeek 凭据配置问题已修复，指定当前 PowerShell 自带安全模块，DPAPI 加密与当前账户 ACL；已实际解密读取成功。密钥位于项目外，不进入 Godot、Git 或日志。
- stdlib Python 本机代理 + WorldSpec v1 双端校验、明确来源、一次结构修复、缓存、注册素材/动作白名单。只绑定127.0.0.1:8788，拒绝浏览器Origin与非预期Host。
- 创作页愿望输入、实时生成进度、真实AI与离线示例区分、已保存世界列表、进入/继续和保留手记重新体验。
- 复用原狐狸森林、美术、键盘/摇杆、冲刺和碰撞。生成数据控制实体、互动规则、有限目标和叙事事件；到达目标后在母狐处洄归，进入既有仪式，再进入手记。
- 生成旅程独立存储；基于真实动作重建进度，距离约束互动，保留备份、主档缺失恢复、未来主档/备份保护。旧章节玩家位置未被新体验写入。
- 手记只归纳实际执行动作；事实仅引用原有ID，核实状态未更改。原 UI、序章、星盘、配乐和正式 Release 门禁保留。

## 验证证据

- 真实DeepSeek狐狸生成：deepseek-flash，prompt 1287 / completion 681 / total 1968 tokens；首次通过，未修复。生成AI数据已由Godot再次校验。
- Godot → 本机 HTTP → 代理：PASS（复用前述真实输出缓存，不重复计费）。
- 真实DeepSeek不支持身份请求：马克笔明确返回unsupported_identity；prompt 1271 / completion 29 / total 1300 tokens。两次付费调用总3268 tokens；未声称这是人民币账单金额。
- Python协议测试9项；Godot协议9断言；持久化18断言全部通过。
- check.ps1 完整13/13通过。四项知识仍待核实，未绕过Release门禁。
- Windows真实OpenGL图形运行：创作→世界→移动约44.8像素→暂停保存返回→继续→互动目标→洄归→手记→重新体验保留旧手记，PASS。
- 图形自动验收将角色定位至各互动对象附近，实际执行距离检查和正式动作接口；不是人工全程寻路或Android触控验收。定时事件用推进本地时钟验证，不是180秒连跑。
- 已复查五张完整截图；修复出生点角色重叠、HUD阅读性、动作按钮屏外锚点与冲刺区域重叠、初次打开目录错误、旧照明节点未入树释放问题。最后图形日志无脚本错误和资源泄漏警告。

## 日常启动

1. 在项目目录运行 `python -X utf8 server/world_server.py` 并保持窗口开启，或使用 tools/start-world-server.ps1（若本机脚本策略拦截，用 powershell.exe -NoProfile -ExecutionPolicy Bypass -File 指定该脚本，仅当前进程生效）。
2. Godot 打开 project.godot，F5，入洄进入导航后选择创作，输入狐狸愿望并生成。当前本机服务在开发期间已启动。
3. 可主动选择离线示例；它会清楚标注非实时生成。已进入的创作保存在当前Windows/Godot用户数据的world_engine目录，下次可继续或保留手记重新体验。
4. 可重复验收：python -X utf8 -m unittest discover -s server -p test_world_engine.py；Godot --headless --path . --script tools/verify_world_engine.gd；verify_world_session.gd。图形验收 tools/verify_generated_forest.gd 默认显式离线样本；传 -- --live 可验证 build/deepseek-live-result.json 的真实AI输出。verify_world_live.gd 会实际请求本机代理，未命中缓存时可能产生API费用。

## 真实边界与后续工作

- 当前只支持forest_fox_v1动物探索模板。不是任意新地图或美术生成，也不是所有身份已实现。原有完整五幕内容尚未全部开发，首个新闭环为有限目标的可操作狐狸体验。
- 手记为真实事件的确定性归纳；尚未接入游玩中的后续AI事件调用或AI润色手记。问洄独立窗口仍明确未联网，本轮AI接入用于创作生成。
- 尚未做Android导出/安装/触控、长时间稳定性、线上后端认证/部署/限流、系统性移动地图可达性真机验证。本机127.0.0.1不是可供安卓线上访问的地址，开发真机可使用adb reverse，正式版需部署服务器。
- 新创作文件尚未接入原两层清除事务，设置页与确认文案已明确只清除内置旅程和档案，创作文件保留。备份当前保留全部代际，长期保留策略和创作删除功能待M6整合。
- M0 Godogen仅源码/格式审查，没有宣称Codex宿主加载验证或安装成功。未引入未授权的第三方依赖或图像付费服务。
- 本轮只做本地Git提交；未推送、未修改main。
