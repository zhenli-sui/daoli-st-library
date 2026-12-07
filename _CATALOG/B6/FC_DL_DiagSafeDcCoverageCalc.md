# FC_DL_DiagSafeDcCoverageCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fLambdaDd` | `REAL` | — | 检出危险失效 /h / Dangerous detected |
| `fLambdaDu` | `REAL` | — | 未检出危险失效 /h / Dangerous undetected |
| `fLambdaSd` | `REAL` | — | 检出安全失效 /h / Safe detected |
| `fLambdaSu` | `REAL` | — | 未检出安全失效 /h / Safe undetected |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDcDangerousPct` | `REAL` | — | 危险侧 DC % / Dangerous-side DC |
| `fDcSafePct` | `REAL` | — | 安全侧 DC % / Safe-side DC |
| `fSpuriousPerYear` | `REAL` | — | 年误停车次数 / Spurious trips per year |
| `bDcLow` | `BOOL` | — | 危险侧 DC<60% / DC too low |
| `bSpuriousHigh` | `BOOL` | — | 误停车>1 次/年 / Spurious trips too frequent |

## 调用示例

```iecst
// 输出需声明同名变量：fDcDangerousPct_o : REAL, fDcSafePct_o : REAL, fSpuriousPerYear_o : REAL, bDcLow_o : BOOL, bSpuriousHigh_o : BOOL
r := FC_DL_DiagSafeDcCoverageCalc(fLambdaDd := 1.0, fLambdaDu := 1.0, fLambdaSd := 1.0, fLambdaSu := 1.0, fDcDangerousPct => fDcDangerousPct_o, fDcSafePct => fDcSafePct_o, fSpuriousPerYear => fSpuriousPerYear_o, bDcLow => bDcLow_o, bSpuriousHigh => bSpuriousHigh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fLambdaDd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaDu` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaSd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambdaSu` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
