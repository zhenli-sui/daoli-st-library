# FC_DL_McPalletChangerCycle

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 VDI 3200 加工中心辅助时间定义、机床 APC 厂商动作时序

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rClampSec` | `REAL` | — | 夹紧/松开 [s] |
| `rRotateSec` | `REAL` | — | 回转 [s] |
| `rLiftSec` | `REAL` | — | 升降 [s] |
| `rMachSec` | `REAL` | — | 加工 [s] |
| `nStations` | `INT` | — | 台位数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCycleSec` | `REAL` | — | 交换总时间 [s] |
| `rOverlapPct` | `REAL` | — | 重叠率 [%] |
| `rEffCycSec` | `REAL` | — | 有效节拍 [s] |

## 调用示例

```iecst
// 输出需声明同名变量：rCycleSec_o : REAL, rOverlapPct_o : REAL, rEffCycSec_o : REAL
r := FC_DL_McPalletChangerCycle(rClampSec := 1.0, rRotateSec := 1.0, rLiftSec := 1.0, rMachSec := 1.0, nStations := 1, rCycleSec => rCycleSec_o, rOverlapPct => rOverlapPct_o, rEffCycSec => rEffCycSec_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rClampSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRotateSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLiftSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMachSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
