# FC_DL_PortReeferTempDeviation

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <冷藏集装箱温度管理规范> 第 4 节温度偏差 与 <冷链货损判定> 累计暴露

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBoxC` | `REAL` | — | 箱内温度 [°C] |
| `rSetC` | `REAL` | — | 设定 [°C] |
| `rBandC` | `REAL` | — | 允许偏差 [°C] |
| `rDtS` | `REAL` | — | 周期 [s] |
| `rAccDegH` | `REAL` | — | 历史累计 [°C·h] |
| `rAccLimitDegH` | `REAL` | — | 上限 [°C·h] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAccOut` | `REAL` | — | 本周期末累计 [°C·h] |
| `rDevC` | `REAL` | — | 本周期超带量 [°C] |
| `bSpikeFail` | `BOOL` | — | TRUE = 瞬时超 3 倍带（可能冷机故障） |

## 调用示例

```iecst
// 输出需声明同名变量：rAccOut_o : REAL, rDevC_o : REAL, bSpikeFail_o : BOOL
r := FC_DL_PortReeferTempDeviation(rBoxC := 1.0, rSetC := 1.0, rBandC := 1.0, rDtS := 1.0, rAccDegH := 1.0, rAccLimitDegH := 1.0, rAccOut => rAccOut_o, rDevC => rDevC_o, bSpikeFail => bSpikeFail_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rBoxC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSetC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBandC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDtS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
