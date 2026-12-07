# MoonRinexObs 项目申报书

**参赛账号** 123123213weqw　**版本** 0.1.0　**语言** MoonBit　**许可** Apache-2.0

测绘数据交接、基准站预检和 GNSS 后处理都需要从多星座观测文件中选取同一时间窗，保留精确历元、接收机头信息和缺测标志。MoonRinexObs 把这条流程做成可安装的纯 MoonBit 库，命令行提供文件审计和选择导出。

项目读取 RINEX 3.00–3.04 observation 记录，逐星座解释观测码 schema，处理 continuation、空观测、LLI/SSI、钟差和 flag 2–6 事件。时间比较采用 100 ns 整数刻度。导出保留数值原拼写及未知头信息，并重算观测列、卫星数与首末观测时间。可用性报告逐卫星和码给出已有观测机会、缺测数量及载波相位 LLI bit 0/1。

| 公开样例 | 独立 GeoRinex 1.16.2 对照 |
|---|---|
| gAGE 混合星座 3.01 | 2 个历元、14 颗卫星，126 个观测字段、163 个参考指标字段一致。 |
| CEDA 接收机 3.03 节选 | 64 个历元、2 颗 Galileo 卫星，960 个观测字段、1,024 个参考指标字段一致。 |
| CEDA 时间窗与四码选择 | 导出 25 个历元，100 个观测字段与 125 个指标字段重新读入一致。 |

原文件和导出文件均逐字段复核。GeoRinex 未公开 L1/L2 之外的 LLI，额外频段由本库的字段保留及专项测试验证。公开例的数值保持存储约定，比例、相位及时标信息随头记录保留。输出文件建立时保护已有文件。完整证据含来源 SHA-256 和一键差分脚本。

```sh
moon run cmd/main --target js -- audit examples/ceda-64epochs.obs
moon run cmd/main --target js -- select examples/select-ceda.json
python scripts/verify.py
```

近似生态中 GeoRinex 面向 Python/xarray 读取，Rust rinex 提供更多 GNSS 格式。项目贡献为可跨 MoonBit 后端调用的观测交换、精确选择和质量证据。输入边界为未压缩 ASCII OBS 文件，保留校正元数据供下游解释。核心实现与样例、错误处理、单测和参考对照均在同一公开版本中交付。

[GitHub](https://github.com/123123213weqw/moon-rinexobs) · [MoonCakes](https://mooncakes.io/docs/123123213weqw/moon_rinexobs@0.1.0) · [完整申报书](proposal-full.md) · [IGS 3.04 规范](https://files.igs.org/pub/data/format/rinex304.pdf)
