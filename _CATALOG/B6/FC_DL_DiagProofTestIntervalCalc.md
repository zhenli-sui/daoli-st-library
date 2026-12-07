# FC_DL_DiagProofTestIntervalCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fTargetPfd` | `REAL` | — | 目标 PFDavg / Target PFDavg |
| `fLambdaDuPerH` | `REAL` | — | λDU /h / Dangerous undetected rate |
| `fProofCoverage` | `REAL` | — | 证明测试覆盖率 PTC 0~1 / Proof test coverage |
| `iVotingCode` | `INT` | — | 1=1oo1 2=1oo2 / Voting architecture |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fMaxIntervalH` | `REAL` | — | 允许最大间隔 h / Max interval |
| `fMaxIntervalMonths` | `REAL` | — | 折算月数 / Max interval in months |
| `fLambdaEff` | `REAL` | — | 有效 λDU /h / Effective lambda |
| `bAnnualEnough` | `BOOL` | — | 年度测试是否满足 / Annual test sufficient |

## 调用示例

```iecst
// 输出需声明同名变量：fMaxIntervalH_o : REAL, fMaxIntervalMonths_o : REAL, fLambdaEff_o : REAL, bAnnualEnough_o : BOOL
r := FC_DL_DiagProofTestIntervalCalc(fTargetPfd := 1.0, fLambdaDuPerH := 1.0, fProofCoverage := 1.0, iVotingCode := 1, fMaxIntervalH => fMaxIntervalH_o, fMaxIntervalMonths => fMaxIntervalMonths_o, fLambdaEff => fLambdaEff_o, bAnnualEnough => bAnnualEnough_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fTargetPfd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaDuPerH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fProofCoverage` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iVotingCode` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
