# FC_DL_SimHeatExchangerNtu

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Incropera《Fundamentals of Heat and Mass Transfer》第 11 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMdHot` | `REAL` | — |  |
| `rCpHot` | `REAL` | — |  |
| `rThIn` | `REAL` | — |  |
| `rMdCold` | `REAL` | — |  |
| `rCpCold` | `REAL` | — |  |
| `rTcIn` | `REAL` | — |  |
| `rUA` | `REAL` | — |  |
| `bCounterFlow` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQ` | `REAL` | — | 换热量 [kW] |
| `rThOut` | `REAL` | — | 热侧出口 [°C] |
| `rTcOut` | `REAL` | — | 冷侧出口 [°C] |
| `rEps` | `REAL` | — | 有效度 [-] |
| `rNtu` | `REAL` | — | 传热单元数 [-] |
| `rCr` | `REAL` | — | 热容比 [-] |
| `bValid` | `BOOL` | — | 段 1｜入参校验：热容流率必须为正，否则一切无量纲量无意义 |

## 调用示例

```iecst
// 输出需声明同名变量：rQ_o : REAL, rThOut_o : REAL, rTcOut_o : REAL, rEps_o : REAL, rNtu_o : REAL, rCr_o : REAL, bValid_o : BOOL
r := FC_DL_SimHeatExchangerNtu(rMdHot := 1.0, rCpHot := 1.0, rThIn := 1.0, rMdCold := 1.0, rCpCold := 1.0, rTcIn := 1.0, rUA := 1.0, bCounterFlow := TRUE, rQ => rQ_o, rThOut => rThOut_o, rTcOut => rTcOut_o, rEps => rEps_o, rNtu => rNtu_o, rCr => rCr_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMdHot` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCpHot` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rThIn` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMdCold` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
