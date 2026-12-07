# FC_DL_DiagSafeFailureFractionCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fLambdaS` | `REAL` | — | 安全失效率 /h / Safe failure rate |
| `fLambdaDd` | `REAL` | — | 检出危险失效率 /h / Dangerous detected rate |
| `fLambdaDu` | `REAL` | — | 未检出危险失效率 /h / Dangerous undetected rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSffPct` | `REAL` | — | 安全失效分数 % / Safe failure fraction |
| `fTotalLambda` | `REAL` | — | 总失效率 /h / Total failure rate |
| `iMaxSilHft0` | `INT` | — | HFT=0 下最大 SIL / Max SIL at HFT=0 |
| `bSffLow` | `BOOL` | — | SFF<60（限 SIL1，需改架构） / SFF below 60 |

## 调用示例

```iecst
// 输出需声明同名变量：fSffPct_o : REAL, fTotalLambda_o : REAL, iMaxSilHft0_o : INT, bSffLow_o : BOOL
r := FC_DL_DiagSafeFailureFractionCalc(fLambdaS := 1.0, fLambdaDd := 1.0, fLambdaDu := 1.0, fSffPct => fSffPct_o, fTotalLambda => fTotalLambda_o, iMaxSilHft0 => iMaxSilHft0_o, bSffLow => bSffLow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fLambdaS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaDd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaDu` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
