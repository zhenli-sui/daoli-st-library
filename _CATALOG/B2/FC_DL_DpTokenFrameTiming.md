# FC_DL_DpTokenFrameTiming

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 PI PROFIBUS DP 规范 令牌轮转与槽时间（Tslot/Tsdr/Ttr）定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBaudKbit` | `INT` | — | 波特率 [kbit/s] |
| `nStations` | `INT` | — | 主站数 |
| `nFrameBytes` | `INT` | — | 帧字节数 |
| `rTsdrMs` | `REAL` | — | Tsdr [ms] |
| `rProcMs` | `REAL` | — | 处理时间 [ms] |
| `rWatchdogMs` | `REAL` | — | 看门狗 [ms] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBitTimeUs` | `REAL` | — | 位时间 [us] |
| `rTtrMs` | `REAL` | — | 令牌循环 [ms] |
| `bWdgFit` | `BOOL` | — | 看门狗够用 |

## 调用示例

```iecst
// 输出需声明同名变量：rBitTimeUs_o : REAL, rTtrMs_o : REAL, bWdgFit_o : BOOL
r := FC_DL_DpTokenFrameTiming(nBaudKbit := 1, nStations := 1, nFrameBytes := 1, rTsdrMs := 1.0, rProcMs := 1.0, rWatchdogMs := 1.0, rBitTimeUs => rBitTimeUs_o, rTtrMs => rTtrMs_o, bWdgFit => bWdgFit_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBaudKbit` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nStations` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFrameBytes` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTsdrMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
