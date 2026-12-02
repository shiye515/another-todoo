# 研究笔记 T4：专利与开源许可证（image-discretization-algorithms）

- 角色：researcher
- 检索开始：2026-11-30；本文件整理：2026-12-01
- 状态：**第二步完成（部分）**（T4b 续作，2026-12-01；第 7 节原 Coverage Status 由 8.10 的收尾表覆盖）
- 说明：本文件只记录事实与风险提示，不构成法律意见。所有公开号、日期、状态均以本次实际打开的页面为准；只在搜索结果里见到、没有打开页面的专利单列为"搜索结果线索（未核实）"。

## 0. 读取方式与数据质量说明

- 专利页通过 `WebFetch` 打开。该工具由一个小模型阅读页面后作答，所以下文"读到"的含义是"经 WebFetch 摘要模型转述读到"，不是原始页面文本逐字核对；转述可能有误差。写入最终报告前，建议对公开号、优先权日、法律状态、届满日用第二来源复核。
- 4 个 Google Patents 页面均在权利要求部分之前被截断，权利要求均未从 Google Patents 读到。仅 US10353266B2 另用 Justia 页面补读了权利要求 1–2（同为转述）。
- Google Patents 页面自带的免责声明（经 WebFetch 转述）：Google 对其法律状态信息的准确性不作保证。
- 未抓取任何 PDF，未 clone / 下载 / 执行任何第三方代码。

### 检索记录（本次实际执行的搜索）

| 编号 | 查询 | 结果 |
|---|---|---|
| S1 | `site:patents.google.com electrophoretic display dithering multicolor image processing E Ink` | 失败：搜索服务限流（MCP error -429），三次尝试均无结果 |
| S2 | `site:patents.google.com electrophoretic display "lookup table" color image conversion E Ink` | 首次带站点限定时限流；工具改为不带站点限定重跑后返回结果 |
| S3 | `site:patents.google.com "error diffusion" color palette electrophoretic display E Ink Composites` | 返回结果 |

S1–S3 同时并发发出，是触发限流的可能原因（`inference`）。续作时建议逐条串行搜索。

## 1. 专利清单表

### 1.1 问题 1：电子纸多色图像处理专利（已打开页面 4 件）

| 公开号 | 标题 | 受让人 | 优先权日 | 法律状态（Google Patents 显示） | 预期届满 | 相关性 | 读取状态 | URL |
|---|---|---|---|---|---|---|---|---|
| US10353266B2 | Color sets for low resolution dithering in reflective color displays | E Ink Corp | 2014-09-26（页面标注为推定） | Active | 估算 2034-09-26；页面"Adjusted expiration" 2036-03-31 | 高 | Google Patents 页已打开（书目、法律状态、摘要转述读到；权利要求被截断）；Justia 页已打开（权利要求 1–2 转述读到） | https://patents.google.com/patent/US10353266B2/en |
| US10467984B2 | Method for rendering color images | E Ink Corp | 2017-03-06（页面标注为推定） | Active | 估算 2037-03-06；页面"Adjusted expiration" 2038-03-12 | 高 | Google Patents 页已打开（书目、法律状态、说明书片段读到；摘要未出现在抓取内容中；权利要求未读到）；第二步经 Justia 补读发明内容概述（见 8.6） | https://patents.google.com/patent/US10467984B2/en |
| WO2022094384A1 | Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays | E Ink Corp | 2020-11-02 | Ceased | 按优先权日估算 2040-11-02；页面"Anticipated expiration" 2023-05-02（为该 WO 自身的显示值） | 低 | Google Patents 页已打开（书目、法律状态、摘要转述读到；权利要求未读到） | https://patents.google.com/patent/WO2022094384A1/en |
| US9811923B2 | Stochastic temporal dithering for color display devices | SnapTrack Inc | 2015-09-24 | Active, expires 2036-01-13 | 估算 2035-09-24；页面"Adjusted expiration" 2036-01-13 | 低 | Google Patents 页已打开（书目、法律状态、说明书定义片段读到；摘要未出现在抓取内容中；权利要求未读到） | https://patents.google.com/patent/US9811923B2/en |

说明：
- "预期届满"的估算值 = 优先权日 + 20 年，**未计入期限调整 / 延长**；页面显示的届满日单列，供对照。
- US9811923B2 不是电子纸专利（受让人为 SnapTrack Inc，页面显示其曾转让给 Qualcomm MEMS Technologies, Inc.），因在 S3 搜索中出现而一并记录。
- 简报要求问题 1 找 8–12 件，目前只打开了 4 件，未达标；第二步另命中 6 件 E Ink / BOE 候选（见 8.2），页面未能打开。

### 1.2 逐件记录（问题 5 要求的字段）

#### US10353266B2

- 标题（原文）：Color sets for low resolution dithering in reflective color displays
- 标题（中文概括）：用于反射式彩色显示器低分辨率抖动的颜色集合
- 受让人：E Ink Corp（页面显示 current assignee 与 original assignee 相同）
- 优先权日：2014-09-26（页面标注为推定，非法律结论）
- 申请日：2015-09-25
- 公开日：2019-07-16（授权）
- Google Patents 法律状态：Active；Adjusted expiration 2036-03-31
- 预期届满估算（优先权日 + 20 年，未计入期限调整 / 延长）：2034-09-26
- 摘要要点（WebFetch 转述）：一种在反射式显示器上渲染图像的方法，每个像素只能渲染有限数量的颜色，每种颜色由波形查找表中存储的预定波形组渲染；还涉及为"最佳色彩还原"选择颜色，以及渲染彩色图像，其中每个像素的颜色选自包含至少红、绿、蓝、青、品红、黄、黑、白的集合。
- 权利要求 1（Justia 页转述）：一种电泳显示器，具有多个用于显示彩色图像的像素，每个像素可渲染 8–64 种颜色；其中两种颜色的 C* 值低于 5，六种颜色的 C* 值高于 10，且这六种颜色在六个色相角扇区（约 0–60°、60–120°、120–180°、180–240°、240–300°、300–360°）各占一种。权利要求 2：该两种低 C* 颜色为白色和黑色。
- 同族：US20160091770A1（未打开）。页面时间线中列出的延续申请：US11402718B2、US11846861B2、US12181766B2（未打开）。
- 相关性：高。理由：其颜色集合为"黑、白 + 六个色相扇区各一色"[2]，与目标设备的 6 色（黑/白/黄/红/蓝/绿）在构成上相近；但已读到的权利要求 1 是"电泳显示器"装置权利要求。

#### US10467984B2

- 标题（原文）：Method for rendering color images
- 标题（中文概括）：渲染彩色图像的方法
- 受让人：E Ink Corp（current 与 original 相同）
- 优先权日：2017-03-06（页面标注为推定；第二步经 Justia 读到其优先权为临时申请 62/467,291，2017-03-06 提交 [6]）
- 申请日：2018-03-02
- 公开日：2019-11-05
- Google Patents 法律状态：Active（状态表另列 2019-11-05 "Application granted"）；Adjusted expiration 2038-03-12
- 预期届满估算（优先权日 + 20 年，未计入期限调整 / 延长）：2037-03-06
- 摘要要点：**摘要未读到**（抓取内容中未出现）。说明书片段（WebFetch 转述）：涉及在"只有一组有限原色可用"的情况下对彩色图像做半色调（half-toning）的方法与装置，用以减轻彩色电光（例如电泳）显示器上的"像素化面板泛光（pixelated panel blooming）"；并涉及估计彩色显示器色域的方法。第二步经 Justia 补读到发明内容概述（Summary of Invention）的转述（见 8.6 与证据 [6]）。
- 权利要求 1：**未读到**（Google Patents 页面截断；第二步 Justia 页的权利要求部分同样被截断，仍未逐条读到）。
- 同族：US20180254020A1（未打开）。页面时间线中列出的后续申请：US11094288B2、US11527216B2、US12100369B2（未打开）。
- 相关性：高（`inference`）。理由：主题为"有限原色下的彩色图像半色调"，与本项目"六色调色板上的抖动"最接近；且 [6] 的概述显示其机制是"有限原色调色板上的逐像素调色板修改 + 最小误差选择 + 误差传播"，权利要求仍未读到，无法判断保护范围是否涉及图像处理软件本身。

#### WO2022094384A1

- 标题（原文）：Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays
- 标题（中文概括）：在多色电泳显示器中实现原色集合的增强推拉波形
- 受让人：E Ink Corp（current 与 original 相同）
- 优先权日：2020-11-02
- 申请日：2021-11-01
- 公开日：2022-05-05
- Google Patents 法律状态：Ceased；Anticipated expiration 2023-05-02
- 预期届满估算（优先权日 + 20 年，未计入期限调整 / 延长）：2040-11-02（这是按优先权日做的算术估算；页面对该 WO 自身显示的预期届满为 2023-05-02，两者含义不同）
- 摘要要点（WebFetch 转述）：针对四粒子电泳介质（一组散射粒子加三组减色粒子）的增强推拉驱动波形，以及在驱动电压至少五档的条件下为目标颜色状态确定优选波形的方法。
- 权利要求 1：**未读到**（页面截断）。
- 页面上列出的同族 / 国家阶段成员（均未打开）：KR1020237015059A → KR102761800B1；AU2021368779A → AU2021368779B2；CA3192715A → CA3192715C；CN202610876865.7A → CN122551727A；KR1020257002781A → KR102921118B1；JP2023524896A → JP7629092B2；CN202180071682.3A → CN116490913B；EP21887709.0A → EP4200835B1；AU2024202428A（分案，2024 年优先权）；JP2024092951A → JP7669568B2；JP2025067383A → JP2025105639A。（WebFetch 说明：页面中未见到"Also published as"标题，以上取自页面的优先权 / 同族链接。）
- 相关性：低（`inference`）。理由：主题是显示驱动波形，处于面板驱动层面，与 App 内的图像处理距离较远。

#### US9811923B2

- 标题（原文）：Stochastic temporal dithering for color display devices
- 标题（中文概括）：彩色显示设备的随机时间抖动
- 受让人：SnapTrack Inc（current 与 original 相同；页面显示 2015-11-20 曾转让给 QUALCOMM MEMS TECHNOLOGIES, INC.，2016-08-31 转回 SnapTrack）
- 优先权日：2015-09-24
- 申请日：2015-09-24
- 公开日：2017-11-07
- Google Patents 法律状态：Active, expires 2036-01-13；Adjusted expiration 2036-01-13
- 预期届满估算（优先权日 + 20 年，未计入期限调整 / 延长）：2035-09-24
- 摘要要点：**摘要未读到**（抓取内容中未出现）。说明书定义片段（WebFetch 转述）：一种装置，其显示元件"能够显示 N 种原色"，使用具有 M 个分区的"随机屏（stochastic screen）"以及 K 个时间子帧，通过时空抖动减少闪烁。
- 权利要求 1：**未读到**（页面截断；读到的只是说明书中的定义性文字，不是权利要求）。
- 同族：US20170091960A1；相关 PCT/US2016/052514 及其公开 WO2017053238A1（均未打开）。
- 相关性：低（`inference`）。理由：涉及显示器的时间子帧抖动，不是电子纸，也不是面向静态图像的调色板量化。

### 1.3 问题 2：经典半色调 / 抖动专利（背景）

第一步未开始。第二步通过 Google Patents 批量接口命中 4 件经典专利（US5535020A、EP0593304B1、US5477305A、US5313287A，见 8.3），但页面均未能打开核实，只有接口返回的书目字段与算术估算届满。"经典算法本身是否仍受有效专利保护"仍无逐件核实的结论。

### 1.4 问题 3：图像像素化 / 像素画生成专利

第二步的针对性查询（US 与 CN）均被限流 / 反爬阻断，无已打开核实的专利；仅有低相关性候选 CN110189246B（接口命中，见 8.4）。**blocked**。

### 1.5 问题 4：电子纸上的色彩量化 / 抖动增阶专利

第二步命中两个高相关候选：US10444592B2（E Ink，RGB→缩减色彩集合）与 US8456414B2（Sipix，电泳显示 gamma 调整 + 误差扩散），均为"接口命中（页面未打开）"，见 8.2。已打开的 US10353266B2、US10467984B2（问题 1）在主题上与此交叉。

### 1.6 搜索结果线索（未核实）

以下条目只在搜索结果或已打开页面的链接中见到，**没有打开页面**，不描述其权利要求内容。

**A. 来自 S2 / S3 搜索结果（未打开）**

| 线索 | 搜索结果中显示的标题 | 备注 |
|---|---|---|
| TWI930768B | Method of driving a color electrophoretic display to form images | 搜索结果给出的地址为 patents.google.com/patent/TWI930768B/en |
| WO2016061042A1 | （搜索结果未给出标题；描述为法文说明书） | 搜索结果给出的地址为 www.google.com/patents/WO2016061042A1?cl=fr |
| CA3200340C | Method and apparatus for rendering color images | 搜索摘要提到其 CPC 分类含"误差扩散显示中间调"，未打开核实 |
| CA3272129A1 | Method and apparatus for rendering color images | 同上 |
| WO2010027810A1 | （仅在 S3 结果摘要中被提及为"E Ink 较早的电泳显示误差扩散专利"） | 搜索结果未给出地址，未打开 |
| US12444372B2 | Display device and method of compensating image data | 出自 patsnap 页面链接，相关性看起来较低 |
| Justia 受让人列表页 | Patents assigned to E Ink Corporation（第 12 页） | 可作为续作时列举 E Ink 专利的入口 |

**B. 在已打开页面中被列出但未打开**

- US10353266B2 的同族与延续申请：US20160091770A1、US11402718B2、US11846861B2、US12181766B2 [1]
- US10467984B2 的同族与后续申请：US20180254020A1、US11094288B2、US11527216B2、US12100369B2 [3]
- WO2022094384A1 的同族 / 国家阶段成员：见 1.2 中该专利的清单 [4]
- US9811923B2 的同族：US20170091960A1、WO2017053238A1 [5]

## 2. 证据表

| # | 来源 | URL | 关键断言 | 类型 | 置信度 | 读取状态 |
|---|---|---|---|---|---|---|
| 1 | Google Patents：US10353266B2 "Color sets for low resolution dithering in reflective color displays" | https://patents.google.com/patent/US10353266B2/en | 受让人 E Ink Corp；优先权日 2014-09-26；申请日 2015-09-25；授权 2019-07-16；状态 Active；Adjusted expiration 2036-03-31；摘要为有限颜色 + 波形查找表的渲染方法 | primary | 中高（经 WebFetch 转述） | 已打开；书目与状态、摘要转述读到；权利要求被截断未读到 |
| 2 | Justia Patents：US 10,353,266 | https://patents.justia.com/patent/10353266 | 权利要求 1：电泳显示器，每像素可渲染 8–64 色，两种颜色 C*<5、六种颜色 C*>10 且在六个色相扇区各占一种；权利要求 2：两种低 C* 颜色为白与黑 | secondary（USPTO 全文转载） | 中（仅转述，未逐字核对） | 已打开；权利要求 1–2 转述读到 |
| 3 | Google Patents：US10467984B2 "Method for rendering color images" | https://patents.google.com/patent/US10467984B2/en | 受让人 E Ink Corp；优先权日 2017-03-06；申请日 2018-03-02；公开 2019-11-05；状态 Active；Adjusted expiration 2038-03-12；说明书片段涉及有限原色下的彩色图像半色调 | primary | 中高（书目与状态）；中（说明书片段为转述） | 已打开；摘要与权利要求未读到 |
| 4 | Google Patents：WO2022094384A1 "Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays" | https://patents.google.com/patent/WO2022094384A1/en | 受让人 E Ink Corp；优先权日 2020-11-02；申请日 2021-11-01；公开 2022-05-05；状态 Ceased；Anticipated expiration 2023-05-02；摘要为四粒子电泳介质的驱动波形 | primary | 中高（经 WebFetch 转述） | 已打开；书目与状态、摘要转述读到；权利要求未读到 |
| 5 | Google Patents：US9811923B2 "Stochastic temporal dithering for color display devices" | https://patents.google.com/patent/US9811923B2/en | 受让人 SnapTrack Inc（曾转让给 Qualcomm MEMS Technologies, Inc. 后转回）；优先权日 2015-09-24；公开 2017-11-07；状态 Active, expires 2036-01-13；说明书定义片段涉及随机屏与时间子帧抖动 | primary | 中高（书目与状态）；中（说明书片段为转述） | 已打开；摘要与权利要求未读到 |
| 6 | Justia Patents：US 10,467,984（第二步补读） | https://patents.justia.com/patent/10467984 | 发明内容概述（Summary of Invention）转述：electro-optic display 含"palette of primaries"的色域；处理器接收第一、第二像素输入值，将输入等效为修正输入，越界时投影到色域，选最小误差原色（"thereby defining a first best primary value set"），用修正输入替换调色板中的原色（"to produce a modified palette"，调色板随此前像素输出变化，补偿 blooming / crosstalk），计算误差并对第二像素用该误差与修改后调色板重复该过程；优先权为临时申请 62/467,291，2017-03-06 提交；授权 2019-11-05 | secondary（USPTO 全文转载） | 中（经 WebFetch 转述） | 已打开；Summary 转述读到；权利要求部分被截断未逐条读到；法律状态未在该页读到 |
| 7 | WebSearch 结果（Wikipedia "Atkinson dithering" 等链接；链接页未直接打开） | https://en.wikipedia.org/wiki/Atkinson_dithering | Atkinson 抖动（Bill Atkinson，Apple，约 1983–84，仅扩散 75% 误差到 6 邻域）与 Ostromoukhov 2001 系数表均未检索到专利或使用限制的证据；Ostromoukhov 2001 PDF 公开在作者主页 | secondary | 低-中（经搜索摘要模型转述，未逐页打开链接） | 未直接打开链接页 |

证据表共 7 条，仍低于简报建议的 15–25 件专利；另有 8.2 / 8.3 的接口命中候选未升级为证据条目。

## 3. 研究发现

### 3.1 直接读到的断言

1. US10353266B2（E Ink Corp）在 Google Patents 上显示 `Active`，Adjusted expiration 为 2036-03-31；优先权日 2014-09-26，授权日 2019-07-16 [1]。其权利要求 1（经 Justia 页面转述）限定为一种电泳显示器：每个像素可渲染 8–64 种颜色，其中两种颜色 C*<5（权利要求 2：白与黑），六种颜色 C*>10 并在六个色相角扇区各占一种 [2]。
2. US10467984B2（E Ink Corp）显示 `Active`，Adjusted expiration 为 2038-03-12；优先权日 2017-03-06 [3]。说明书片段称其涉及"只有一组有限原色可用时"的彩色图像半色调方法与装置，用以减轻彩色电光显示器上的"像素化面板泛光"，并涉及估计显示器色域的方法 [3]。第二步经 Justia 补读其发明内容概述：有限原色调色板 + 逐像素调色板修改 + 最小误差原色选择 + 误差传播（见 [6] 与 8.6）。其权利要求仍未逐条读到 [3][6]。
3. WO2022094384A1（E Ink Corp）显示 `Ceased`，Anticipated expiration 为 2023-05-02；优先权日 2020-11-02 [4]。摘要涉及四粒子电泳介质的增强推拉驱动波形，以及在驱动电压至少五档时为目标颜色状态确定优选波形的方法 [4]。
4. US9811923B2（SnapTrack Inc）显示 `Active, expires 2036-01-13`；优先权日 2015-09-24 [5]。页面显示其 2015-11-20 曾转让给 QUALCOMM MEMS TECHNOLOGIES, INC.，2016-08-31 转回 SnapTrack [5]。说明书定义片段提到可显示 N 种原色的显示元件、具有 M 个分区的"随机屏"以及 K 个时间子帧 [5]。
5. 页面显示的届满日均晚于"优先权日 + 20 年"的估算：US10353266B2 页面 2036-03-31，估算 2034-09-26 [1]；US10467984B2 页面 2038-03-12，估算 2037-03-06 [3]；US9811923B2 页面 2036-01-13，估算 2035-09-24 [5]。
6. 本次抓取的 4 个 Google Patents 页面均在权利要求部分之前被截断 [1][3][4][5]。
7. 第二步：Google Patents 批量接口（xhr/query）前 10 条查询成功返回书目字段，随后页面直连返回 `Sorry…` 反爬页、WebFetch 对 patents.google.com 返回 503、接口查询返回非 JSON（见 8.1）。
8. 第二步：libimagequant 的 COPYRIGHT 文件原文写明其"contains extensive changes and additions by Kornel Lesiński licensed under GPL v3 or later"（见 8.5.1，经 `gh api` 直接读取文件内容）。

### 3.2 多源推断

- `inference`：US10353266B2 的颜色集合结构（黑、白加六个色相扇区各一色）[2] 与目标设备的 6 色（黑/白/黄/红/蓝/绿）在构成上相近。将其相关性评为"高"是基于这一结构相似性，不是基于任何权利要求比对。
- `inference`：US10467984B2 所述"有限原色下的彩色图像半色调"[3] 及其发明内容概述所述机制 [6] 与本项目"六色调色板上的抖动"在主题上最接近，相关性评为"高"；权利要求未逐条读到，无法判断其保护范围是否涉及图像处理软件本身。
- `inference`：WO2022094384A1 与 US9811923B2 的主题（驱动波形、显示器的时间子帧抖动）[4][5] 处于显示驱动 / 面板层面，与运行在 macOS / iOS 上的图像处理 App 距离较远，相关性评为"低"。
- `inference`：页面届满日晚于 20 年估算的原因可能是期限调整；本次读到的页面内容没有解释原因，此项为推断。
- `inference`：AU2022200251A1 / US20240061303A1 / US20230230553A1 与已打开专利的标题、优先权日一致，疑为其家族成员（见 8.2），未打开核实。
- `inference`：US5535020A（void and cluster，DEC）与 Ulichney 1993 论文的关联基于受让人 + 标题匹配，未从页面读到发明人字段（见 8.3）。
- `inference`：robertkist/libdither 的 LICENSE 为短再分发条款文本，形似 BSD/MIT 风格，但只读了前 6 行，类型未判定。

### 3.3 未解决问题

- US10353266B2 的方法权利要求、US10467984B2 的全部权利要求均未读到 [1][3][6]。
- 各专利的同族 / 延续申请（见 1.6 B）内容与状态未知。
- WO2022094384A1 的 `Ceased` 与 2023-05-02 是该 WO 自身在页面上的状态；其国家阶段成员（如 EP4200835B1、CN116490913B）的状态未知 [4]。
- S1 查询因限流失败而无结果，不能据此认为该方向没有专利。
- 第二步新增的 8 件接口命中候选（8.2 / 8.3）页面均未打开，法律状态未知；问题 3 无任何已核实条目。

## 4. 开源许可证表

第一步没有核实任何许可证；第二步用 `gh api repos/<owner>/<repo>/license` 批量核实（2026-12-01），结果见 8.5 与 8.5.1。**本表保留第一步原状作为记录，核实结果以 8.5 / 8.5.1 为准。**

| 仓库 | 许可证 | 对闭源分发（含 App Store）的要求 | 核实方式 |
|---|---|---|---|
| ImageOptim/libimagequant | 未核实 → 见 8.5.1 | 未核实（简报所问"是否 GPLv3 + 商业双许可"：COPYRIGHT 出现 "GPL v3 or later" 字样；"商业双许可"未核实） | `gh api` license 端点 + 读 COPYRIGHT 文件头部 |
| makew0rld/didder | GPL-3.0（LICENSE，GitHub 识别） | 待读许可证文本评估；GPL-3.0 为强 copyleft 许可证，闭源分发场景的义务需按其文本评估（风险提示，非法律意见） | `gh api` license 端点 |
| makew0rld/dither | MPL-2.0（LICENSE，GitHub 识别） | 待读许可证文本评估（MPL-2.0 为文件级 copyleft） | `gh api` license 端点 |
| robertkist/libdither | GitHub 未自动识别（NOASSERTION）；LICENSE 为短再分发条款（见 8.5.1） | 未核实 | `gh api` license 端点 + 读 LICENSE 前 6 行 |
| giventofly/pixelit | MIT（LICENSE，GitHub 识别） | 待读许可证文本评估 | `gh api` license 端点 |
| virtualritz/dithereens | 仓库存在但 license 端点 404（无可识别许可证文件），未核实 | 未核实 | `gh api` license 端点 + `gh api repos/` 存在性检查 |
| dalpil/structure-aware-dithering | MIT（LICENSE，GitHub 识别） | 待读许可证文本评估 | `gh api` license 端点 |
| astropulse/pixelart | repos API 404：仓库不存在（可能已改名 / 转私有），未核实 | 不适用（仓库不可访问） | `gh api` repos 端点 |
| Pillow（python-pillow/Pillow） | GitHub 未自动识别（NOASSERTION）；LICENSE 开头为 PIL 版权声明（见 8.5.1），完整类型未判定 | 未核实 | `gh api` license 端点 + 读 LICENSE 前 6 行 |
| ImageMagick（ImageMagick/ImageMagick） | GitHub 未自动识别（NOASSERTION）；LICENSE 为自定义 "ImageMagick License"（见 8.5.1），具体条款未读到 | 未核实 | `gh api` license 端点 + 读 LICENSE 前 6 行 |

## 5. 风险提示清单（非法律意见）

> 以下只是事实整理与风险提示，不是法律意见；本次没有对任何权利要求做侵权比对，也不对"能否使用"下结论。

- R1：US10353266B2（E Ink Corp）状态 Active，页面届满 2036-03-31 [1]；已读到的权利要求 1 是"电泳显示器"装置权利要求 [2]。该专利其余权利要求及其延续申请未读到，不能判断其对"在 App 中生成六色图像"是否有覆盖。
- R2：US10467984B2（E Ink Corp）状态 Active，页面届满 2038-03-12 [3]，主题为有限原色下的彩色图像半色调；[6] 的概述显示其机制与"调色板抖动"主题接近。权利要求仍未逐条读到，是后续最应优先补查的条目。
- R3：E Ink 的延续 / 后续申请（US11402718B2、US11846861B2、US12181766B2、US11094288B2、US11527216B2、US12100369B2）在已打开页面中被列出 [1][3]，但内容与状态均未核实。
- R4：WO2022094384A1 家族的国家阶段成员状态未知 [4]；WO 自身显示 `Ceased` 不代表其家族成员的状态。
- R5：问题 3 无已核实条目（blocked）；问题 1、2、4 的大多数候选未打开页面。"未发现"不等于"不存在"。
- R6：数据质量风险。所有字段经 WebFetch / 搜索摘要模型转述，可能有转述误差 [1]–[7]；第二步的接口命中候选（8.2 / 8.3）只有接口返回的书目字段。
- R7：本节不构成对项目整体专利风险的评估。
- R8：8.2 / 8.3 的候选专利（含 US10444592B2、US8456414B2、US11705079B2、US5535020A、US5477305A、US5313287A 等）页面均未打开，任何条目不得视为已核实；其届满估算为纯算术值。
- R9：开源许可证已确认 SPDX 类型的仅 4 个仓库（didder GPL-3.0、dither MPL-2.0、pixelit MIT、structure-aware-dithering MIT）；libimagequant 出现 "GPL v3 or later" 字样但其"商业双许可"情况未核实。GPL-3.0 等强 copyleft 许可证对闭源 App Store 分发的义务需按许可证原文评估（风险提示，非法律意见）。
- R10：Ostromoukhov 系数表与 Atkinson 抖动在两层检索中均未发现专利 / 使用限制的证据 [7]，但这是"未找到证据"，且链接页未直接打开，不能替代核查结论。
- R11：Google Patents 的反爬阻断（`Sorry…` / 503 / 非 JSON）发生在第二步中段之后，导致后半程无法再核实任何专利页面；后续续作建议换 Justia / Espacenet / FreePatentsOnline 等入口。

## 6. 编号来源列表

1. Google Patents — US10353266B2 "Color sets for low resolution dithering in reflective color displays" — https://patents.google.com/patent/US10353266B2/en
2. Justia Patents — US 10,353,266 "Color sets for low resolution dithering in reflective color displays" — https://patents.justia.com/patent/10353266
3. Google Patents — US10467984B2 "Method for rendering color images" — https://patents.google.com/patent/US10467984B2/en
4. Google Patents — WO2022094384A1 "Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays" — https://patents.google.com/patent/WO2022094384A1/en
5. Google Patents — US9811923B2 "Stochastic temporal dithering for color display devices" — https://patents.google.com/patent/US9811923B2/en
6. Justia Patents — US 10,467,984 "Method for rendering color images" — https://patents.justia.com/patent/10467984
7. WebSearch 结果 — Wikipedia "Atkinson dithering" 等链接（未直接打开） — https://en.wikipedia.org/wiki/Atkinson_dithering

## 7. Coverage Status（第一步原表，收尾结论见 8.10）

| 问题 | 主题 | 状态 | 说明 |
|---|---|---|---|
| 1 | 电子纸多色图像处理专利 | needs follow-up | 已打开 4 件（目标 8–12）；其中 3 件权利要求未读到；S1 查询因限流失败 |
| 2 | 经典半色调 / 抖动专利（背景） | needs follow-up（未开始） | 无任何搜索或打开页面 |
| 3 | 图像像素化 / 像素画生成专利 | needs follow-up（未开始） | 无任何搜索或打开页面 |
| 4 | 电子纸上的色彩量化 / 抖动增阶专利 | needs follow-up（未开始） | 无针对性搜索 |
| 5 | 每件专利记录字段 | 已对 4 件完成，权利要求字段缺口大 | 4 件的书目、状态、届满、摘要已记录；权利要求仅 1 件读到 |
| 6 | 开源许可证核对 | needs follow-up（未开始） | 0 个许可证核实 |
| 7 | Ostromoukhov 系数表与 Atkinson 抖动 | needs follow-up（未开始） | 无任何搜索 |
| 8 | 风险提示清单 | needs follow-up（部分） | 仅基于已打开的 4 件写成 |

### 续作待办（第一步遗留，供追溯）

1. 补读 US10353266B2 与 US10467984B2 的全部权利要求（Google Patents 页会被截断，可用 Justia 等把权利要求放在说明书之前的页面），并打开其延续申请。
2. 串行执行 Q1 剩余查询，打开 1.6 A 中的线索页，补足 8–12 件。
3. Q2、Q3、Q4 的搜索与打开。
4. 用 `gh api` 逐个核实 10 个仓库的许可证。
5. Q7 的 Ostromoukhov 与 Atkinson 检索。
6. 用第二来源复核已记录的书目字段。

## 8. 第二步续作记录（T4b，2026-12-01）

### 8.1 检索方法与限流情况

- 使用 Google Patents 批量查询接口（`https://patents.google.com/xhr/query?url=<编码查询>&exp=`）：第一批 6 条、第二批 4 条查询**成功**返回 JSON（`results.total_num_results` 与 `results.cluster[0].result[].patent` 字段）。
- 随后对 `patents.google.com/patent/<号>/en` 的 7 次直接抓取全部返回 `Sorry…` 反爬页；等待约 18–23 秒并以不同 User-Agent 重试 5 页仍全部为 `Sorry…`；第三批 3 条接口查询返回非 JSON；`WebFetch` 打开 patents.google.com 返回 HTTP 503（疑因短时间连续请求触发限流 / 反爬；`inference`，页面未给出原因）。
- 因此本步新增专利以"接口返回的书目字段"记录，标注读取状态为 `接口命中（页面未打开）`；实际打开核实的只有 Justia 的 US10467984B2 页（见 8.6）。

### 8.2 接口返回的候选清单（问题 1 / 4：电子纸多色图像处理）

各条目的标题、受让人、优先权日为接口返回值，未经页面逐字核对。

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | 相关性初评 | 读取状态 |
|---|---|---|---|---|---|
| US10444592B2 | Methods and systems for transforming RGB image data to a reduced color set | E Ink Corporation | 2017-03-09 | 高（RGB→缩减色彩集合，与六色调色板映射直接同题） | 接口命中；`WebFetch` 重试返回 503（页面未打开） |
| US8456414B2 | Gamma adjustment with error diffusion for electrophoretic displays | Sipix Imaging, Inc. | 2008-08-01 | 高（电泳显示上的 gamma 调整 + 误差扩散，问题 4 直接同题） | 接口命中（页面未打开） |
| US11705079B2 | Color image processing method and device, electronic ink screen, and storage medium | BOE Technology Group Co., Ltd. | 2020-12-07 | 高（电子墨水屏彩色图像处理方法 + 设备，非 E Ink 系厂商） | 接口命中（页面未打开） |
| US20240061303A1 | Color sets for low resolution dithering in reflective color displays color | E Ink Corporation | 2014-09-26 | 中（标题与优先权日与 US10353266B2 一致，疑为其家族公开文本；`inference`） | 接口命中（页面未打开） |
| AU2022200251A1 | Method and apparatus for rendering color images | E Ink Corporation | 2017-03-06 | 中（标题与优先权日与 US10467984B2 一致，疑为其同族；`inference`） | 接口命中（页面未打开） |
| US20230230553A1 | Method and apparatus for rendering color images | E Ink Corporation | 2020-11-02 | 中（E Ink 同名家族公开文本） | 接口命中（页面未打开） |
| US11250761B2 | Methods for driving electro-optic displays | E Ink Corporation | 2013-03-01 | 低-中（驱动方法层面） | 接口命中（页面未打开） |
| US8665206B2 | Driving method to neutralize grey level shift for electrophoretic displays | Sipix Imaging, Inc. | 2010-08-10 | 低（驱动方法层面） | 接口命中（页面未打开） |

检索记录：`q=("error diffusion")&assignee="E Ink Corporation"`（total=20）、`q=(multicolor electrophoretic display dithering image processing)&country=US`（total=79）。查询串为接口实际执行值。

### 8.3 经典半色调 / 抖动早期专利（问题 2，接口命中）

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | "优先权日+20 年"算术估算届满 | 读取状态 |
|---|---|---|---|---|---|
| US5535020A | Void and cluster apparatus and method for generating dither templates | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 | 接口命中（页面未打开；assignee=DEC 的检索仅命中 2 条，即本条与下条） |
| EP0593304B1 | Generation of templates having homogeneously distributed binary elements | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 | 接口命中（页面未打开；与上条同日同题，疑为同族欧洲成员；`inference`） |
| US5477305A | Method and apparatus for halftone rendering of a gray scale image using a blue noise mask | Research Corporation Technologies | 1990-12-04 | 约 2010-12-04 | 接口命中（页面未打开） |
| US5313287A | Imposed weight matrix error diffusion halftoning of image data | Hewlett-Packard Company | 1993-04-30 | 约 2013-04-30 | 接口命中（页面未打开） |

说明：上表届满为纯算术估算（优先权日 + 20 年），**未打开页面核实实际法律状态，也未计入期限调整**。US5535020A 即 Ulichney void-and-cluster 方法的对应专利这一关联，是从"受让人 Digital Equipment Corporation + 标题 void and cluster"得出的匹配（`inference`），不是从页面读到的发明人字段。检索记录：`q=("blue noise mask")&assignee="Digital Equipment Corporation"`（total=2）、`q=(halftone "blue noise")&before=priority:19950101`（total=64）。另：Canon 的误差扩散打印专利（如 US8899715B2、US8205953B2 等，来自 `q=(error diffusion halftoning printing)&assignee="Canon Kabushiki Kaisha"`，total=3811）仅出现在接口结果中，未收录为候选，属"搜索结果线索（未核实）"。

### 8.4 问题 3（像素画专利）当前状态

- 针对性查询 `q=("pixel art" conversion image)&country=US`、`q=(像素画 图像 生成 方法)&country=CN` 及两次重试均返回非 JSON（限流 / 反爬）；`q=(像素化 图像 风格化)&country=CN`（total=33224）返回的 CN 结果多为一般"图像风格化 / 风格迁移"，未见明确以"像素画生成"为题的专利。
- 问题 3 暂无已打开核实的专利；仅有低相关性候选 CN110189246B（图像风格化生成方法、装置及电子设备，北京字节跳动网络技术有限公司，优先权日 2019-05-15，接口命中，页面未打开）。**blocked**。

### 8.5 开源许可证核实（`gh api repos/<owner>/<repo>/license`，2026-12-01）

| 仓库 | GitHub license API 返回 | 路径 | 备注 |
|---|---|---|---|
| ImageOptim/libimagequant | NOASSERTION（未自动识别） | COPYRIGHT | 类型待读文件核实 |
| makew0rld/didder | GPL-3.0 | LICENSE | 已识别 |
| makew0rld/dither | MPL-2.0 | LICENSE | 已识别 |
| robertkist/libdither | NOASSERTION（未自动识别） | LICENSE | 有 LICENSE 文件，类型待读文件核实 |
| giventofly/pixelit | MIT | LICENSE | 已识别 |
| virtualritz/dithereens | 404 Not Found | — | license 端点无此路径 |
| dalpil/structure-aware-dithering | MIT | LICENSE | 已识别 |
| astropulse/pixelart | 404 Not Found | — | 同上待复核 |
| python-pillow/Pillow | NOASSERTION（未自动识别） | LICENSE | 类型待读文件核实 |
| ImageMagick/ImageMagick | NOASSERTION（未自动识别） | LICENSE | 类型待读文件核实 |

### 8.5.1 许可证文件原文补充（`gh api` 直接读取文件头部，2026-12-01）

- **ImageOptim/libimagequant**（COPYRIGHT 头部原文）："libimagequant is derived from code by Jef Poskanzer and Greg Roelofs licensed under pngquant's original license (at the end of this file), and contains extensive changes and additions by Kornel Lesiński licensed under GPL v3 or later." → 文件出现 "GPL v3 or later" 字样；简报所问"商业双许可"在该片段中**未出现、未核实**。
- **robertkist/libdither**（LICENSE 头部原文）："Copyright (C) 2022-2025 Robert Kist / Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met: 1. Redistributions of source code must retain the above copyright notice, this …" → 短再分发条款；形似 BSD/MIT 风格（`inference`，仅读前 6 行，类型未判定）。
- **python-pillow/Pillow**（LICENSE 头部原文）："The Python Imaging Library (PIL) is / Copyright © 1997-2011 by Secret Labs AB / Copyright © 1995-2011 by Fredrik Lundh and contributors / Pillow is the friendly PIL fork." → 完整许可证类型未判定（GitHub 标 NOASSERTION）。
- **ImageMagick/ImageMagick**（LICENSE 头部原文）：自定义 "ImageMagick License"（自述网址 https://imagemagick.org/license/），文件开头为"It allows you to:"的白话摘要，**该摘要列表未读到**；具体条款未核实。
- **virtualritz/dithereens**：`gh api repos/virtualritz/dithereens` 返回 full_name（仓库存在），但 license 端点 404 → 仓库内无可被 GitHub 识别的许可证文件；许可状态未核实。
- **astropulse/pixelart**：`gh api repos/astropulse/pixelart` 返回 404 → 仓库不可访问（可能已改名、转私有或删除）；未核实。

### 8.6 页面打开核实记录（第二步）

- **Justia：US 10,467,984（US10467984B2）已打开**（https://patents.justia.com/patent/10467984 ，经 WebFetch 转述，记为证据 [6]）：
  - 标题 "Method for rendering color images"，受让人 E Ink Corporation；授权 2019-11-05；申请日页显示 "Mar 2, 2018"；最早优先权为临时申请 Ser. No. 62/467,291，2017-03-06 提交。法律状态未在该页读到（页面在 Patent History 前截断）。
  - 发明内容概述（Summary of Invention）转述：electro-optic display 具有带 "palette of primaries" 的色域；处理器 (a) 接收第一、第二像素的输入色值；(b) 将第一输入等效为修正输入；(c) 越界时投影到色域；(d) 将修正 / 投影后的输入与各原色值比较、选最小误差原色（"thereby defining a first best primary value set"）；(e) 用修正输入替换调色板中的该原色（"to produce a modified palette"），调色板随此前像素输出变化（补偿 blooming / crosstalk）；(f) 计算误差值；(g)–(i) 用该误差与修改后调色板对第二像素重复该过程。即"有限原色调色板 + 逐像素调色板修改 + 误差传播"的半色调方法。
  - 该 Justia 页的权利要求部分同样被截断，权利要求仍未逐条读到；权利要求总数无法清点。
- **Google Patents：US10444592B2 的 `WebFetch` 返回 HTTP 503**，未读取；该候选维持"接口命中（页面未打开）"。
- 其余候选（8.2 / 8.3）页面均未打开。

### 8.7 问题 7：Ostromoukhov 系数表与 Atkinson 抖动（2026-12-01，1 次 WebSearch）

查询词："Ostromoukhov error diffusion coefficients table SIGGRAPH 2001 patent license restriction Atkinson dithering patent Apple"。结果（经搜索摘要模型转述，**链接页未直接打开**，二次来源，证据 [7]）：

- Ostromoukhov 2001（"A Simple and Efficient Error-Diffusion Algorithm"）：未发现该系数表存在专利或使用限制的证据；论文 PDF 公开在作者主页（https://www.iro.umontreal.ca/~ostrom/varcoeffED/SIGGRAPH01_varcoeffED.pdf ）；系数表按像素强度索引、给出 A10/A11/A01 变量系数，被广泛再实现（Observable notebook、Zhou–Fang 2003 等后续工作）。
- Atkinson 抖动：Bill Atkinson 在 Apple Computer 约 1983–84 年为 Macintosh 1-bit 显示开发；特点是只把 75% 的误差扩散到 6 个邻域像素、丢弃 25%；搜索未发现它被申请专利的证据，目前被大量自由实现（Wikipedia、beyondloom.com、ascii-magic.com 等条目）。
- 结论措辞：两层检索均为"未发现限制的证据"，**不等于不存在限制**；且本次未直接打开上述链接页核实原文。风险提示见 R10。

### 8.8 证据表补充

见第 2 节证据表新增的 [6]（Justia US10467984B2 补读）与 [7]（Q7 WebSearch 结果）。

### 8.9 风险提示补充（非法律意见）

见第 5 节新增的 R8–R11。

### 8.10 第二步收尾 Coverage Status（覆盖第 7 节原表）

| 问题 | 主题 | 状态 | 说明 |
|---|---|---|---|
| 1 | 电子纸多色图像处理专利 | partial | 已打开 4 件（第一步）+ US10467984B2 经 Justia 补读发明内容概述（[6]）；另 6 件 E Ink / BOE 候选接口命中但页面被反爬阻断未打开；目标 8–12 件未达 |
| 2 | 经典半色调 / 抖动专利（背景） | partial | 接口命中 4 件经典专利（US5535020A、EP0593304B1、US5477305A、US5313287A，见 8.3），优先权 1990–1993；页面未打开，法律状态无核实结论 |
| 3 | 图像像素化 / 像素画生成专利 | blocked | US / CN 针对性查询被限流 / 反爬，无已核实条目；仅有低相关候选 CN110189246B（未打开） |
| 4 | 电子纸上的色彩量化 / 抖动增阶专利 | partial | 命中 US10444592B2（E Ink）、US8456414B2（Sipix）两个高相关候选，页面未打开 |
| 5 | 每件专利记录字段 | partial（改善） | US10467984B2 补读发明内容概述与临时优先权号；其余同第一步 |
| 6 | 开源许可证核对 | partial | 10 仓库全部执行了 license API；4 个已确认 SPDX（didder GPL-3.0、dither MPL-2.0、pixelit MIT、structure-aware MIT）；libimagequant 读到 "GPL v3 or later" 字样（商业双许可未核实）；libdither / Pillow / ImageMagick 读了文件头未判定类型；dithereens 无许可证文件；astropulse/pixelart 仓库 404 |
| 7 | Ostromoukhov 系数表与 Atkinson 抖动 | partial | 1 次 WebSearch：未发现专利 / 使用限制证据（二次来源转述，链接页未直接打开，见 8.7） |
| 8 | 风险提示清单 | done（随证据更新） | R1–R11，均标注非法律意见 |

### 后续待办（供第三步参考）

1. 换 Justia / Espacenet / FreePatentsOnline 打开 8.2 / 8.3 的 10 件候选，补法律状态与权利要求；优先 US10444592B2、US8456414B2、US11705079B2、US5535020A。
2. 补读 US10467984B2 与 US10353266B2 的逐条权利要求（Justia 页也被截断，可试 FreePatentsOnline / patentscope）。
3. 问题 3：换非 Google 入口重试 US / CN 像素画专利查询。
4. 许可证：读 robertkist/libdither、python-pillow/Pillow、ImageMagick 的 LICENSE 全文判定类型；读 libimagequant COPYRIGHT 全文核实"商业双许可"；为 virtualritz/dithereens 找迁移后的仓库；确认 astropulse/pixelart 的新地址。
5. Q7：直接打开 Wikipedia Atkinson dithering 页与 Ostromoukhov 主页核实"无限制"说法。
