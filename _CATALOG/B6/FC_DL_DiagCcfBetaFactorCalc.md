# FC_DL_DiagCcfBetaFactorCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fBetaFactor` | `REAL` | — | 共因 β 因子 / Beta factor |
| `fLambdaDuPerH` | `REAL` | — | λDU /h / Dangerous undetected rate |
| `fProofIntervalH` | `REAL` | — | 证明测试间隔 h / Proof test interval |
| `fMtthH` | `REAL` | — | MTTR h / Mean time to repair |
| `nChannels` | `INT` | — | 并行通道数（2~3） / Channel count |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPfdIndep` | `REAL` | — | 独立项 PFD / Independent term |
| `fPfdCcf` | `REAL` | — | 共因项 PFD / CCF term |
| `fCcfShare` | `REAL` | — | 共因占比 0~1 / CCF share |
| `bThirdChannelUseless` | `BOOL` | — | 第三通道无效（占比>50%） / Third channel ineffective |
| `bBetaHigh` | `BOOL` | — | β 偏高（>0.1） / Beta high |

## 调用示例

```iecst
// 输出需声明同名变量：fPfdIndep_o : REAL, fPfdCcf_o : REAL, fCcfShare_o : REAL, bThirdChannelUseless_o : BOOL, bBetaHigh_o : BOOL
r := FC_DL_DiagCcfBetaFactorCalc(fBetaFactor := 1.0, fLambdaDuPerH := 1.0, fProofIntervalH := 1.0, fMtthH := 1.0, nChannels := 1, fPfdIndep => fPfdIndep_o, fPfdCcf => fPfdCcf_o, fCcfShare => fCcfShare_o, bThirdChannelUseless => bThirdChannelUseless_o, bBetaHigh => bBetaHigh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fBetaFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaDuPerH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fProofIntervalH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMtthH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
