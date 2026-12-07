<p align="center">
  <img src="222.jpg" alt="洄 HUI · 历万物之生，见天地之广" width="100%">
</p>

<div align="center">

[![PLAY HUI](https://img.shields.io/badge/PLAY_HUI-开启万物之旅-397C78?style=for-the-badge)](https://play.nian-ai.cn)

[万物之旅](#experience)　·　[狐狸世界](#forest)　·　[知微](#knowledge)　·　[在线体验](#play)　·　[源码](#repository)

</div>

---

## 01 / 关于洄 · About

> **让知识从被阅读，走向被经历。**

我们认识世界的方式，是否受限于自身的存在？

洄 HUI 是一个 AI 原生沉浸式生命体验与知识探索项目。我们希望将自然科学、人文知识与自由探索相连接，让用户以另一种存在的视角重新认识世界。

**历万物之生，见天地之广。**

<a id="experience"></a>
## 万物之旅 · Experience

万物星盘 → 入境 → 初觉 → 自由探索 → 知微 → 洄归

<table><tr><td width="50%"><a href="docs/showcase/star-chart.png"><img src="docs/showcase/star-chart.png" alt="三环万物星盘与中央入洄入口"></a><br><b>从星盘出发</b><br>选择赤狐，走进「林间初醒」。</td><td width="50%"><a href="docs/showcase/exploration.png"><img src="docs/showcase/exploration.png" alt="林间初醒，狐狸身旁可见第一束微光的方向提示"></a><br><b>从身体开始认识世界</b><br>初觉结束后，轻触开始探索。沿浅色小径走，或停在草木旁倾听。</td></tr></table>

<a id="forest"></a>
## 首个生命世界 · The Fox World

<a href="docs/showcase/forest.png"><img src="docs/showcase/forest.png" width="100%" alt="七区森林全景，左侧花间空地、中央清溪木桥和右上古树由浅色小径连接"></a>

林间初醒、小径、花间空地、百鸟林、古树、清溪与岩坡共享一片连续的森林。草木随风摆动，桥下的溪水仍在流。松鼠有自己的觅食与警觉行为。上图取自当前游戏场景的全景镜头，点击可查看 2172 × 724 原图，沿小径辨认七个区域。

<a id="knowledge"></a>
## 知微 · Knowledge

初次入林，顺着气流走近草叶上的暖金星光。点开插画，看看叶片怎样借助阳光制造养分；再点画面，回到刚才站立的草地。十五张插画对应十五处林间细节。古树另设结构观察与循水演绎，供玩家深入探究。

## AI 创生与知乎知识生态 · Intelligence

~~~mermaid
flowchart LR
 A[生命旅程] --> B[记录真实经历]
 B --> C[画卷与生命手记]
 B --> D[服务端 AI 接口]
 D --> E[受约束的生成结果]
 classDef sea fill:#082737,color:#D8DDD8,stroke:#507D91
 classDef green fill:#397C78,color:white
 class A,B sea
 class C,D,E green
~~~

游戏已实现离线记录与手记。项目保留服务端 AI 接口，本次公网版本的在线调用待验证。知乎授权检索仍待接入验收。

<a id="play"></a>
## 在线体验 · Play

**[在浏览器中进入洄 HUI →](https://play.nian-ai.cn/)**

推荐桌面 Chrome。首次进入需要加载约 145 MB 的引擎与游戏数据。点击「入洄」，选择「赤狐」。方向键移动，Shift 奔跑；手机横持，用左下摇杆移动，右侧按钮感知。第一次试玩建议先找到草叶星光，再去溪边寻找木桥。

## 技术架构 · Architecture

Godot 4.7.2 通过 Compatibility 渲染器输出单线程 WebAssembly。Nginx 提供 HTTPS 固定入口，浏览器从独立版本目录下载引擎与 PCK。客户端负责输入、生态模拟与旅程记录，AI 凭据仅由服务端持有。

<a id="repository"></a>
## 快速开始与源码 · Repository

用对应版本的 Godot 打开仓库根目录的 project.godot，按 F5 启动主场景。场景位于 scenes/，游戏逻辑位于 scripts/，世界配置与素材分别位于 data/ 和 assets/。仓库开发约定见[开发工作流](docs/dev-workflow.md)。当前线上候选与仓库源码仍在整合。

## 开发路线与团队 · Roadmap & Credits

洄 HUI 项目团队正在补齐移动端实走、逐张知识动画和浏览器存档回归。游戏内公开试玩的授权与原始插画、字体、音乐的再分发许可分别管理。

---

**从现实出发，向万物而行，携理解而归。**