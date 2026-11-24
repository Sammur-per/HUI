# 字体授权复核 · Noto Serif SC（2026-11-24）

本轮范围为**授权资料复核**。按任务要求：**不下载、不接入、不打包**字体文件。以下结论用于决策，不构成法律意见。

## 1. 结论摘要

| 项 | 结论 |
| --- | --- |
| 许可证 | SIL Open Font License 1.1（OFL-1.1，2007-02-26 版） |
| 商用 | **允许**（可与软件一起打包、嵌入、再分发，也可随软件销售） |
| 单独售卖字体 | **不允许**（OFL 明确禁止单纯售卖字体本体） |
| 修改（含子集化） | 允许，但**必须改名**：不得继续使用 Reserved Font Name |
| 应用内注明出处 | 不强制；但分发时必须随附 OFL 许可证全文与版权声明 |
| 对 HUI 的影响 | 若要**子集化打包**（本项目 351 个汉字，必须子集），产物**不能**再叫 "Noto Serif SC"，需另起家族名并保留 OFL 声明 |
| 版本注意 | Noto CJK 在 **1.002 之前**是 Apache 2.0，**1.002 起**改为 OFL 1.1；集成时必须锁版本并记录 |

## 2. 逐条依据

1. **OFL 1.1 本体条款**（Reserved Font Name 条款）：
   > "No Modified Version of the Font Software may use the Reserved Font Name(s) unless explicit written permission is granted by the corresponding Copyright Holder."
   来源：[Google Fonts · Noto Serif 许可证页](https://fonts.google.com/noto/specimen/Noto+Serif/license)

2. **CJK 系列的许可证变更**：
   > "prior releases of the CJK fonts were issued under the Apache 2 license. This was changed to the SIL OFL v1.1 starting with Version 1.002."
   来源：[Debian fonts-noto-cjk · README.third_party](https://sources.debian.org/src/fonts-noto-cjk/1:1.004+repack2-2/README.third_party/)

3. **可打包/嵌入/随软件销售，但衍生品不得用保留名**：
   > "The fonts, including any derivative works, can be bundled, embedded, redistributed and/or sold with any software provided that any reserved names are not used by derivative works."
   来源：[Noto 授权摘要（第三方整理）](https://github.com/arthurreboulsalze/retrorecomp/blob/e51658c5547722ce60fe4c78d49eb803be245bfc/licenses/Noto.md)

4. **Source Han / Noto CJK 的共同版权与保留名**：Noto CJK 与 Source Han 同源（Adobe + Google），Source Han 侧保留名为 `Source`。
   来源：[notocjksc README（CTAN 镜像）](http://ctan.tikz.jp/fonts/notocjksc/README.md)

## 3. 未能从一手文件确认的部分（如实标注）

- 本环境的网络访问**无法直接抓取** `raw.githubusercontent.com` 与 `fonts.google.com` 的原始 LICENSE 文本（`fetch failed` / GitHub LICENSE 路径 404），因此：
  - **未**从原始 LICENSE 字节确认 Noto CJK 构建里 Reserved Font Name 的确切字符串（是 `Noto` 还是同时包含 `Adobe`/`Source`）。
  - 上述第 1、3 条来自 Google Fonts 许可证页与第三方整理的**引用文本**，与 OFL 1.1 标准条款一致，可信度高，但严格意义上属于二手引用。
- **建议**：正式集成前，由有网络权限的同事下载官方包（[notofonts/noto-cjk releases](https://github.com/notofonts/noto-cjk/releases)）并核对包内 `LICENSE` 原文，把 SHA256 与版本号记入 `docs/ASSET_CATALOG.json`。

## 4. 若获批接入，实施清单（本轮未执行）

1. 锁定版本与文件：`NotoSerifSC-*.otf`（或可变字体），记录来源 URL、版本、下载日期、SHA256。
2. 子集化：用 `pyftsubset` 只保留 `data/*.json` 与 UI 实际用到的字符（当前统计 **351 个唯一汉字**，脚本可复算）。
3. **改名**：家族名改为项目自有名（如 `Hui Serif SC`），修改 `name` 表 ID 1/4/6/16/17，避免违反保留名条款。
4. 随包分发 `OFL.txt` 与版权声明（`res://licenses/` 并在「设置 · 关于」中可达）。
5. 在 `docs/ASSET_CATALOG.json` 登记：`source_type: THIRD_PARTY`、`license: OFL-1.1`、`commercial_use: allowed`、`status: review`，等人工审核后再置 `approved`。
6. 验收：408/600/1000 三档字号的中文行高、标点挤压、字重匹配；确认包体增量可接受。

## 5. 与上一轮结论的差异

上一轮（`asset_studio/记录/字体选型-2026-11-24.md`）结论是「Noto Serif SC 首选、OFL RFN 要求子集改名」。本轮复核**维持该结论**，新增两点：

- 明确了 **1.002 版本分界**（此前 Apache 2.0），因此「随便找个旧版就没事」是错误理解。
- 明确了**单独售卖字体禁止**，但**随应用分发完全允许**——HUI 属于后者，不构成障碍。
