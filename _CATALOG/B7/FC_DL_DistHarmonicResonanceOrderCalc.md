# FC_DL_DistHarmonicResonanceOrderCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 14549 电能质量·公用电网谐波

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rScMva` | `REAL` | — | 母线短路容量 [MVA] |
| `rQcKvar` | `REAL` | — | 已投入电容器容量 [kvar] |
| `nOrderH` | `INT` | — | 待评估谐波次数（3/5/7/11/13） |
| `rThdMeasPct` | `REAL` | — | 实测 THD [%] |
| `rThdLimitPct` | `REAL` | — | 按电压等级取的 THD 限值 [%] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rResOrder` | `REAL` | — | 谐振阶次 hr |
| `rAmpFactor` | `REAL` | — | 该次谐波放大倍数 k |
| `rMarginPct` | `REAL` | — | 离谐振点的相对裕度 [%] |
| `bNearResonance` | `BOOL` | — | TRUE = 距谐振点 20% 以内 |
| `bThdOverLimit` | `BOOL` | — | TRUE = THD 超限 |

## 调用示例

```iecst
// 输出需声明同名变量：rResOrder_o : REAL, rAmpFactor_o : REAL, rMarginPct_o : REAL, bNearResonance_o : BOOL, bThdOverLimit_o : BOOL
r := FC_DL_DistHarmonicResonanceOrderCalc(rScMva := 1.0, rQcKvar := 1.0, nOrderH := 1, rThdMeasPct := 1.0, rThdLimitPct := 1.0, rResOrder => rResOrder_o, rAmpFactor => rAmpFactor_o, rMarginPct => rMarginPct_o, bNearResonance => bNearResonance_o, bThdOverLimit => bThdOverLimit_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rScMva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rQcKvar` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOrderH` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rThdMeasPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
