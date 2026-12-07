# FC_DL_RareEarthPhaseRatioCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOrgFlow` | `REAL` | — | 有机相流量 [m3/h] 0.2~50 / Organic flow |
| `rAqFlow` | `REAL` | — | 水相流量 [m3/h] 0.2~50 / Aqueous flow |
| `rRatioSet` | `REAL` | 2.0 | 目标相比 O/A [-] 1.0~5.0 / Ratio setpoint |
| `rTolBand` | `REAL` | 0.05 | 死区半宽 [-] 0.01~0.30 / Deadband half width |
| `rMinFlow` | `REAL` | 0.2 | 防除零下限 [m3/h] 0.1~2.0 / Min flow floor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 输出有效 [-] TRUE/FALSE / Output valid |
| `rPhaseRatio` | `REAL` | — | 实测相比 O/A [-] 0~10 / Measured phase ratio |
| `rDeviationPct` | `REAL` | — | 相比偏差 [%] -100~100 / Ratio deviation |
| `bInBand` | `BOOL` | — | 在死区内 [-] TRUE/FALSE / Inside deadband |
| `nDevLevel` | `INT` | — | 偏差等级 [-] 0/1/2 / Deviation level |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rPhaseRatio_o : REAL, rDeviationPct_o : REAL, bInBand_o : BOOL, nDevLevel_o : INT
r := FC_DL_RareEarthPhaseRatioCalc(rOrgFlow := 1.0, rAqFlow := 1.0, rRatioSet := 1.0, rTolBand := 1.0, rMinFlow := 1.0, bValid => bValid_o, rPhaseRatio => rPhaseRatio_o, rDeviationPct => rDeviationPct_o, bInBand => bInBand_o, nDevLevel => nDevLevel_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rOrgFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAqFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRatioSet` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTolBand` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
