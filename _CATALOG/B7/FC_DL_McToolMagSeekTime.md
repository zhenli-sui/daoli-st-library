# FC_DL_McToolMagSeekTime

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 机床厂商 ATC 作业时序通用规程（链式/盘式刀库）、VDI 3200 加工中心换刀时间定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nMagSize` | `INT` | — | 刀位数 |
| `nFromPos` | `INT` | — | 当前刀位 |
| `nToPos` | `INT` | — | 目标刀位 |
| `rStepSec` | `REAL` | — | 单步时间 [s] |
| `rArmSec` | `REAL` | — | 固定动作时间 [s] |
| `rTargetSec` | `REAL` | — | 目标节拍 [s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nPathLen` | `INT` | — | 寻道步数 |
| `rSeekSec` | `REAL` | — | 寻道时间 [s] |
| `rTotalSec` | `REAL` | — | 总时间 [s] |
| `bOverCycle` | `BOOL` | — | 超节拍 |

## 调用示例

```iecst
// 输出需声明同名变量：nPathLen_o : INT, rSeekSec_o : REAL, rTotalSec_o : REAL, bOverCycle_o : BOOL
r := FC_DL_McToolMagSeekTime(nMagSize := 1, nFromPos := 1, nToPos := 1, rStepSec := 1.0, rArmSec := 1.0, rTargetSec := 1.0, nPathLen => nPathLen_o, rSeekSec => rSeekSec_o, rTotalSec => rTotalSec_o, bOverCycle => bOverCycle_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nMagSize` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFromPos` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nToPos` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rStepSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
