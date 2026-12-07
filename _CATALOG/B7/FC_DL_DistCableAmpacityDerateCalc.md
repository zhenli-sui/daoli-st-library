# FC_DL_DistCableAmpacityDerateCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60364-5-52（载流量表与修正系数：

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBaseA` | `REAL` | — | 基准载流量 [A]（样本或标准表，单根、标准条件） |
| `rLoadA` | `REAL` | — | 当前负载电流 [A] |
| `rKGroup` | `REAL` | — | 成组修正（多根并列/多层） |
| `rKTemp` | `REAL` | — | 环境温度修正 |
| `rKInstall` | `REAL` | — | 敷设方式修正（穿管/桥架/直埋） |
| `rKSoil` | `REAL` | — | 土壤热阻修正（仅直埋有效，空气敷设给 1.0） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAllowedA` | `REAL` | — | 降容后允许载流量 [A] |
| `rUtilPct` | `REAL` | — | 利用率 [%] |
| `bOverload` | `BOOL` | — | TRUE = 利用率超过 100% |
| `nLevel` | `INT` | — | 0 正常 ｜ 1 注意(>80) ｜ 2 过载(>100) |

## 调用示例

```iecst
// 输出需声明同名变量：rAllowedA_o : REAL, rUtilPct_o : REAL, bOverload_o : BOOL, nLevel_o : INT
r := FC_DL_DistCableAmpacityDerateCalc(rBaseA := 1.0, rLoadA := 1.0, rKGroup := 1.0, rKTemp := 1.0, rKInstall := 1.0, rKSoil := 1.0, rAllowedA => rAllowedA_o, rUtilPct => rUtilPct_o, bOverload => bOverload_o, nLevel => nLevel_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rBaseA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rKGroup` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rKTemp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
