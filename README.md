# MoonRinexObs

面向测绘数据预检、GNSS 观测交接和批量后处理的数据交换库。核心由 MoonBit 实现，读取 RINEX 3.00–3.04 未压缩观测文件，按精确时间窗、星座和观测码选择后导出，再核查缺测字段与载波相位 LLI 标志。Node.js 只负责 CLI 文件读写。

## 使用

从仓库根目录运行，MoonBit 工具链与 Node.js 22 或更新版本可用。

```sh
moon run cmd/main --target js -- audit examples/ceda-64epochs.obs
moon run cmd/main --target js -- select examples/select-ceda.json
moon run cmd/main --target js -- data _build/ceda-galileo.obs
```

第二条命令输出 25 个历元，保留 Galileo 的 C1C、L1C、C5Q、L5Q。请求路径相对于 JSON 文件，输出目标必须尚不存在。

## 公共库

```sh
moon add 123123213weqw/moon_rinexobs@0.1.0
```

导入 `123123213weqw/moon_rinexobs` 后可调用以下接口。

```moonbit
let source = @rinex.parse(text)
let window = source.select(
  start=@rinex.parse_time("2018 07 29 00 00 15.0000000"),
  end=@rinex.parse_time("2018 07 29 00 08 15.0000000"),
  systems=["E"],
  codes=["C1C", "L1C"],
)
let output = window.write()
let report = window.report_json()
```

时间窗为左闭右开，历元按年月日时分和每秒 10,000,000 个整数刻度比较。文件的时间系统声明保持原样。每颗卫星根据其星座的观测码列表解释列，空观测与 LLI/SSI 分开保留。数值原始拼写、接收机钟差、未知头记录、事件记录和 flag 4 的观测 schema 更新均可往返。

选择时更新每历元的卫星数、观测码表和首末观测时间，移除失效的卫星总数与逐卫星观测计数。事件记录按顺序保留，为窗口内数据携带站点、接收机及头更新的上下文。导出写入完成并验证后通过同目录文件链接建立目标，已有文件受到保护。

## 验证

```sh
moon test --target js --deny-warn
python -m pip install -r scripts/requirements-verify.txt
python scripts/verify.py
```

独立参考为 GeoRinex 1.16.2。公开 gAGE 混合样例覆盖 2 个历元、14 颗卫星，接收机 CEDA 原始文件节选覆盖 64 个历元、2 颗 Galileo 卫星。原文件的 1,086 个观测列和 1,187 个参考程序公开的指标列逐字段相符，导出重读后再次相符。代码与时间窗选择另核对 100 个字段、125 个指标列。输入 SHA-256、原始来源与节选方法均固定在仓库内。

GeoRinex 1.16.2 仅暴露 L1/L2 的 LLI，其余频段 LLI 保留在本库的往返值和专门单测中。单测覆盖精确时间、缺测、字段指标、schema continuation、头事件、周期滑移记录和错误输入。 [数据来源](examples/SOURCES.json) · [验证脚本](scripts/verify.py)

## 输入和数值口径

- 读取对象为 RINEX 3.00–3.04 ASCII observation 文件。GPS、GLONASS、Galileo、QZSS、BeiDou、IRNSS、SBAS 的独立列 schema 按 C/L/D/S 三字符码解析。每颗卫星数据占一行，末尾空测量允许省略。
- 公共值反映文件中存储的数值。比例、相位改正、天线、时钟、时间系统和其他头元数据一并保留，由后处理使用者按所需解释。保留额外的改正记录可用于追溯源文件的校正约定。
- 可用性 `opportunities` 统计卫星实际出现且含该列的历元。LLI bit 0/1 对应观测中已记录的失锁和半周标志，flag 6 的周跳记录单独列出。
- 单文件上限为 32,000,000 字符、200,000 物理行、4,096 初始头记录、2,000,000 个观测字段，单星座最多 256 列。
- 输入范围包含未压缩观测数据及其字段级质量证据。导航电文、Hatanaka 压缩、时标转换、定位解算和物理周跳推断由下游流程承担。未知头行按原始记录保留。

[简版项目申报书](docs/proposal.md) · [完整项目申报书](docs/proposal-full.md) · [第三方来源](THIRD_PARTY.md)
