# M5 野兔素材检查点

2026-11-22，仅野兔候选与已确认设计记录，尚未实现第3幕。

素材：assets/hare/hare_sheet_candidate_v1.png。内置image_gen生成，透明底；原始提示词见同目录hare_sheet_candidate_v1.prompt.txt，幼狐图集只作画风参考。四格依次为左听、右听、僵住望天、放松。未替换现有素材，未改运行时脚本、玩法数据、摇杆、加速或嗅行为。

截图：screenshots/m5-hare-preview-v1.png。实际Godot 4.7.2 Compatibility窗口1280×900渲染；四格均完整，无邻格残影。米黄纸底、灰棕毛色和幼狐尺寸对照已目视检查。野兔暂以90、幼狐100逻辑单位作对照，野兔尺寸待接入与真机确认。细长耳部在手机中的辨识度与动画尚未验收。

独立预览输出（退出码0）：

```text
M5_ART_PREVIEW PASS size=(1280, 900) frames=4 hare_height=90 fox_height=100
```

PowerShell 5.1实际运行tools/check.ps1（退出码0）：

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

这是既有功能回归结果，不是第3幕验收。捕猎、选择分支、新知识、version5迁移、真机四组合、触屏与FPS均未实现或执行。按用户要求停在野兔素材确认点。
