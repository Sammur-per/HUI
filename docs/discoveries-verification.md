# M4发现知识补充验收

2026-11-22，Godot 4.7.2标准版、PowerShell 5.1、Redmi Note 13 Pro。PR6合并后从最新main 89741e0创建codex/m4-discoveries；第二幕沿用已验收实现。

## 完成内容

facts.json仅包含用户指定的fox_scent和squirrel_cache，两句原文未改，source均为「待核对」，verified均为false。成功写入对应事件后，在同次WorldState更新中按顺序记录discovered_facts，再发送发现信号。拒绝的事件和已经发现的ID不触发纸条。

右上纸条复用一个Panel，多个条目排队、自动淡出，全体子控件忽略输入。参数集中tuning.discovery。后台冻结当前计时，返回继续；读档清空展示队列，不重播发现。存档version4兼容1–3，旧档只补空数组，不从日志回填。提供get_discovered_facts和get_fact副本接口。

## 自动验证

实际运行tools/check.ps1退出0，完整输出见[discoveries-check.txt](discoveries-check.txt)：

```text
PASS a) JSON 语法（10 个文件，空目录跳过）
PASS b) GDScript 解析（36 个脚本，含工程导入）
PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）
PASS d) 约定目录（8/8）
PASS e) events.json 格式与存档读写一致性（含坏档、非法事件、写入失败）
PASS f) M3 数据格式与第一幕流程（序章、迁移、事件、浆果、气味、触控）
PASS g) M4 数据格式与第二幕分支（选择、存读档、迁移、触控与路线）
WARN facts.json fox_scent：未核对（待核对）
WARN facts.json squirrel_cache：未核对（待核对）
PASS h) 发现知识（格式、去重、存档迁移、纸条排队与输入）
PASS 汇总：8/8 检查通过
```

```text
DISCOVERY_TEST PASS assertions=72 schema/trigger/dedup/migration/queue/input
M2_TEST PASS assertions=104
M2_SCENE PASS assertions=10 transition/background/player restore
M3_TEST PASS assertions=50 prologue/migration/events/interaction/scents/multitouch
M4_TEST PASS assertions=100 branches/migration/resume/choice-input/colliders
M1_VERIFY PASS movement/collision/camera/dual-touch/sprint
DISCOVERY_WINDOWS_CAPTURE PASS
DISCOVERY_ANDROID_SNAPSHOTS PASS old-save/movement/ordered-ids/cold-load
```

72项覆盖必填字段、唯一ID、白名单事件、verified布尔、占位出处不允许标真、两句原文与未核对状态、拒绝事件不发现、重复事件去重、同帧两条队列、渐入/渐出及复用节点、后台计时、移动继续、控件不遮挡、读取副本、坏发现数组拒绝、version1–3迁移不回填、加载不重播及新游戏清空。

## 真机验证

tools/deploy-android.ps1实际完成检查、导出、安装和启动。设备查询：

```text
List of devices attached
3b170d7d    device
```

先读取实际旧版M4存档：旧日志已经包含两个嗅闻事件，迁移到version4后discovered_facts仍为空。随后长按Debug新开游戏，实际用摇杆从窝边走到浆果，再走到松鼠；未编辑手机存档或传送角色。

用原生Android触摸助手按住摇杆和加速，第三指点击嗅，分别触发两条发现并拍照。纸条位于右上，摇杆、加速、嗅、交互均可见；截图可见摇杆偏移和加速按压状态。触发前后实际保存位置的x分别增加553.49与49.89单位，证明纸条期间持续移动。数值含截图及后台保存前继续持有的时间，不作为测速基准。

两条的实际发现顺序为：

```json
["fox_scent", "squirrel_cache"]
```

切后台后返回仍续显当前条；随后force-stop并冷启动，纸条不重播，完整JSON快照相等。原始证据见[discoveries-android-results.json](discoveries-android-results.json)。

临时助手初次未在第三指加入前发送MOVE，虽然触发了嗅，但摇杆仍处于中心，因此初次截图不计为移动验证。修正助手后从新游戏重做两条发现，最终以实际坐标差断言通过。游戏移动代码未为此修改，临时助手已从设备清理。

## 截图

- [狐类嗅觉发现，Redmi](screenshots/discovery-android-fox.png)
- [松鼠贮藏发现，Redmi](screenshots/discovery-android-squirrel.png)
- [后台返回续显，Redmi](screenshots/discovery-android-resumed.png)
- [冷启动不重播，Redmi](screenshots/discovery-android-loaded.png)
- [Windows狐类纸条](screenshots/discovery-windows-fox.png)、[Windows松鼠纸条](screenshots/discovery-windows-squirrel.png)

截图为实际渲染，未合成或改字。Windows使用独立测试存档与位置设置检查布局，不替代Android走线。对照style.md检查米黄纸底、细边、深青正文与暖棕标记；未使用默认灰色控件。

## 范围、差距与风险

按确认方案完成。player.gd、virtual_joystick.gd、sprint_button.gd、act1_director.gd、act2_director.gd及既有手感参数未改；第一幕回归通过。没有新增知识文案、编造出处、AI调用或手记界面。PR仅包含本补充及必要的旧测试版本期望更新。

两条知识仍未人工核对，WARN保留；未来AI只能引用facts表内条目，人工核对出处后才可标记verified。Release、不同屏幕与实体手指阅读舒适度未测，本轮未重复长时间FPS采样。启动仍有已记录的系统组件Error/WARN，未见Godot/AndroidRuntime错误或Fatal。停在M4补充，不继续后续里程碑。
