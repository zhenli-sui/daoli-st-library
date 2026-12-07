# FB_DL_SpectroScanSeq

- 类型：**FB** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `tIntegTime` | `TIME` | T#50MS | 积分时间 [ms] 10~100 / Integration time |
| `nAccum` | `INT` | 32 | 累加次数 [-] 8~64 / Accumulation |
| `rLampEnergy` | `REAL` | — | 光源能量 [%] 0~120 / Lamp energy |
| `rRefDevMax` | `REAL` | 1.0 | 参比偏差上限 [%] 0.2~3 / Ref deviation max |
| `rTempPv` | `REAL` | — | 光谱仪温度 [degC] 0~60 / Spectrometer temp |
| `rTempBand` | `REAL` | 2.0 | 温度带宽 [degC] 0.5~5 / Temp band |
| `tWarmTime` | `TIME` | T#900S | 预热时长 [s] 300~1800 / Warm time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_ScanSeq` | — | 相位 [-] 枚举 / Phase |
| `bLampOn` | `BOOL` | — | 光源 [-] TRUE/FALSE / Lamp on |
| `bShutterCmd` | `BOOL` | — | 快门 [-] TRUE/FALSE / Shutter |
| `nScanCount` | `INT` | — | 扫描计数 [-] 0~9999 / Scan count |
| `rSnr` | `REAL` | — | 信噪比 [-] 0~1E6 / SNR |
| `bRefValid` | `BOOL` | — | 参比有效 [-] TRUE/FALSE / Ref valid |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |
| `tScanElapsed` | `TIME` | — | 扫描历时 [ms] 0~10000 / Scan elapsed |

## 调用示例

```iecst
FB_DL_SpectroScanSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, tIntegTime := T#100ms, nAccum := 1, rLampEnergy := 1.0, rRefDevMax := 1.0, rTempPv := 1.0, rTempBand := 1.0, tWarmTime := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `tIntegTime` 边界 | T#0s / T#1ms / T#24h | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
