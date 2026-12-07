# FC_DL_DiagSilPfdAvgCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fLambdaDuPerH` | `REAL` | — | 未检出危险失效率 /h / Dangerous undetected rate |
| `fProofIntervalH` | `REAL` | — | 证明测试间隔 h / Proof test interval |
| `fMtthH` | `REAL` | — | 平均修复时间 h / Mean time to repair |
| `fBetaFactor` | `REAL` | — | 共因 β 因子 0~0.2 / Common cause beta |
| `iVotingCode` | `INT` | — | 1=1oo1 2=1oo2 3=2oo3 / Voting architecture |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPfdAvg` | `REAL` | — | 平均失效概率 / PFDavg |
| `iSilLevel` | `INT` | — | 可达 SIL 等级 1~4 / Achievable SIL |
| `fRrf` | `REAL` | — | 风险降低因子 1/PFD / Risk reduction factor |
| `fCcfShare` | `REAL` | — | 共因项占 PFD 比例 0~1 / CCF share of PFD |
| `bBetaDominant` | `BOOL` | — | 共因项占主导（>50%） / CCF dominant |

## 调用示例

```iecst
// 输出需声明同名变量：fPfdAvg_o : REAL, iSilLevel_o : INT, fRrf_o : REAL, fCcfShare_o : REAL, bBetaDominant_o : BOOL
r := FC_DL_DiagSilPfdAvgCalc(fLambdaDuPerH := 1.0, fProofIntervalH := 1.0, fMtthH := 1.0, fBetaFactor := 1.0, iVotingCode := 1, fPfdAvg => fPfdAvg_o, iSilLevel => iSilLevel_o, fRrf => fRrf_o, fCcfShare => fCcfShare_o, bBetaDominant => bBetaDominant_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fLambdaDuPerH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fProofIntervalH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMtthH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBetaFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
