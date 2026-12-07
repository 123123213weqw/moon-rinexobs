# MoonRinexObs 完整项目申报书

**项目名称** MoonRinexObs

**参赛账号** 123123213weqw

**交付版本** 0.1.0

**实现与许可** MoonBit，Apache-2.0

[GitHub 仓库](https://github.com/123123213weqw/moon-rinexobs) · [固定版本入口](https://github.com/123123213weqw/moon-rinexobs/releases/tag/v0.1.0) · [MoonCakes 包](https://mooncakes.io/docs/123123213weqw/moon_rinexobs@0.1.0)

## 一、实际需求与适用对象

GNSS 观测文件同时包含多个星座、信号码、载波相位与信号强度。数据交接时，接收机记录的空观测、失锁指示、头信息变化和实际观测起止时间都会影响后处理输入。通用表格读取很难保留“某颗卫星当前使用哪套列定义”以及“字段空白和两位指标彼此独立”的语义。

MoonRinexObs 服务于以下流程。基准站维护人员核对某段数据中各星座和信号的观测字段是否缺失，定位输入文件记录的 LLI 状态。测绘人员按作业时段选择观测片段，保留接收机、天线、校正约定与时间系统。GNSS 工具开发者在 MoonBit 工程中直接读取和导出结构化观测，或把报告接入批量数据接收检查。

这三类任务共用同一个库接口。实现提供观察字段和文件转换的依据，处理结果可由标准格式的独立读取器复核。 [IGS RINEX 3.04](https://files.igs.org/pub/data/format/rinex304.pdf) · [GeoRinex 观测数据说明](https://github.com/geospace-code/georinex/blob/main/Readme_OBS.md)

## 二、已实现功能

| 环节 | 当前实现 |
|---|---|
| 文件与头信息 | RINEX 3.00–3.04 ASCII observation 文件，识别版本与 observation 类型，保留未知头行及原始校正元数据。 |
| 多星座列定义 | GPS、GLONASS、Galileo、QZSS、BeiDou、IRNSS、SBAS 使用各自 SYS / # / OBS TYPES，支持多行列定义和头更新事件。 |
| 时间 | 保留年月日时分与每秒 10,000,000 个整数刻度，时间窗左闭右开，按文件声明的原时间系统比较。 |
| 单字段 | 保留 16 列原始拼写，读取存储数值、空观测、LLI 和 SSI，支持 D/E 科学计数法，拒绝非有限数值和非法指标。 |
| 历元 | 保留 receiver clock offset、普通和电源失效历元、flag 2–5 特殊记录、flag 6 周跳记录。flag 4 的列 schema 变化用于解释后续记录。 |
| 选择导出 | 依据时间、星座和观测码过滤，重写列定义与卫星数，更新首末观测时间，移除失效的逐卫星观测计数，验证导出后重新解析。 |
| 报告 | 每卫星与观测码的机会、有效值、空值、载波相位 LLI 失锁及半周指示，另列特殊历元。 |
| 文件入口 | Node.js 负责有界读取、相对路径与输出写入，解析、选择、报告和格式生成由 MoonBit 核心完成。 |

## 三、关键技术

**时间精度。** 测量时刻的第七位小数用整数保存，两个相差 100 ns 的历元可以严格排序。库不先把整段日期转换成浮点秒。输出继续使用原始历元拼写，选择后新生成的头时间使用同样精度。

**schema 绑定。** 首先读取每个星座的观测码顺序，卫星行按该顺序每 16 列拆出测量及两个独立指标。末尾省略的空字段按空观测补齐。flag 4 可以替换后续使用的 schema，既有记录仍带有当时的观测码，因此不会被新 schema 误解释。

**可验证的往返。** 普通导出保留字段拼写和头信息。选择导出重建实际列定义，保持各字段、LLI/SSI 与正确码的对应关系，并按导出后的记录数重写卫星数量。输出先经自身解析器验证，差分脚本再由 GeoRinex 对原文件和导出文件分别读取。

**状态与安全写入。** 解析限制文件字符数、物理行和观测字段预算。错误输入返回 RinexError。文件输出先写同目录临时文件，完成后通过链接建立目标，以此保护原有文件。失败时清理临时文件。

**可用性定义。** opportunities 对应卫星确实出现且存在该码列的历元，present 与 missing 在此集合内计数。载波相位 LLI bit 0 和 bit 1 计数基于文件字段，flag 6 的记录独立呈现。该定义使每个统计都可以回到原始观测数据，而不推断文件之外的预期卫星可见性。

## 四、公开样例和实际结果

样例均来自 GeoRinex 固定提交 8d1210a0f1ada71ff7b8d0484cfaf22ff154a38e 的 MIT 分发。gAGE 样例保留作者和机构说明，原文件逐字节纳入。CEDA 接收机文件保留原头和前 64 个完整历元，各字段不改写。源下载和节选文件的 SHA-256 均在 SOURCES.json 中记录，脚本可按固定来源重建。 [来源与散列](../examples/SOURCES.json) · [重建脚本](../scripts/fetch_fixtures.py)

| 输入和流程 | 结果 |
|---|---|
| gAGE 3.01 混合样例 | 2 个历元，14 颗卫星。126 个观测字段及 163 个参考读取器公开的指标字段均一致。 |
| CEDA 3.03 原始接收机节选 | 64 个历元，2 颗 Galileo 卫星。960 个观测字段及 1,024 个参考指标字段均一致。 |
| 两个样例普通导出与重读 | 导出前后全部公开字段和指标 JSON 相同，GeoRinex 对导出文件再次给出相同的逐字段比较结果。 |
| CEDA 00:00:15 至 00:08:15 时间窗 | 保留 25 个真实存在的历元和四个指定观测码，100 个观测字段及 125 个参考指标字段重读一致。 |
| 已存在输出 | 第二次运行返回错误，已有文件的内容与校验值保持一致。 |
| 错误输入 | 声明卫星数与后续记录不符时返回错误，单测另覆盖非法日期、指标、版本、星座、列及头更新。 |

GeoRinex 1.16.2 公开 L1/L2 的 LLI。CEDA 原输入还有 89 个其他频段的非空 LLI，选择样例包含其中 6 个。这些值由本库保存并参与本库往返一致性，参考比较记录明确列出未公开字段数量。相应位含义另外由人工可复算的字段级测试验证。

本地 JavaScript、Wasm、Wasm GC 各运行 9 个 MoonBit 测试通过，全目标静态检查通过。Native 运行和公共 CI 结果由发布记录给出。 [独立差分脚本](../scripts/verify.py) · [测试源码](../events_wbtest.mbt)

## 五、复现和交付

项目需要 MoonBit，文件 CLI 需要 Node.js 22 及以上。独立差分使用 Python 和 requirements-verify.txt 中的 GeoRinex 1.16.2。

```sh
moon test --target js --deny-warn
moon run cmd/main --target js -- audit examples/ceda-64epochs.obs
moon run cmd/main --target js -- select examples/select-ceda.json
python -m pip install -r scripts/requirements-verify.txt
python scripts/verify.py
```

选择请求包含 input、output 和可选 start、end、systems、codes，时间字段使用六段日历字符串。input 和 output 相对于请求 JSON 所在目录，输出文件必须尚不存在。默认例输出在 _build/ceda-galileo.obs。报告中的 data_epochs 和 availability 可以直接用于后续批量检查。

公共库入口包括 parse、parse_time、ObservationFile.select/write/availability/report_json/data_json。可在新的 MoonBit 工程通过 MoonCakes 安装并使用纯库接口。源仓库交付 README、源代码、必要单测、固定外部输入、来源许可、差分验证脚本和两种篇幅的 Markdown 项目申报书。

## 六、生态职责与当前边界

GeoRinex 提供 Python/xarray 的 RINEX 数据读取和转换，Rust rinex 覆盖更多 GNSS 格式与分析能力。本项目交付可由 MoonBit 目标直接使用的 observation 文件交换、精确选择及字段质量证据。通过标准格式的双侧独立读取核查兼容行为，公开搜索未命中同名 MoonBit 包仅作为选题检索记录。

数值采用原始存储口径，保留 scale factor、phase shift、receiver clock 和时间系统元数据供下游解释。输入范围为每颗卫星一条物理数据行的未压缩 ASCII OBS 文件。导航电文、压缩转换、时标转换、测位和物理周跳推断属于下游处理。

单文件上限为 32,000,000 字符和 200,000 物理行，初始头最多 4,096 行，总观测字段最多 2,000,000，单星座最多 256 个码。解析和报告按现有输入规模逐字段执行，选择保持特殊事件原有顺序，输出附有上下文记录。

核心采用独立实现和 Apache-2.0 许可。参考规范、测试依赖及输入样例来源分别列明，外部分发样例保留 MIT 文本和原作者注释。 [第三方来源](../THIRD_PARTY.md) · [GeoRinex](https://github.com/geospace-code/georinex) · [Rust rinex](https://github.com/nav-solutions/rinex)
