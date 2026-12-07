# FB_DL_MethanolSynthesisLoopSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bStop` | `BOOL` | — | 停车 [-] TRUE/FALSE / Stop |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rBedTemp1` | `REAL` | — | 床层温度1 [degC] 0~320 / Bed temp 1 |
| `rBedTemp2` | `REAL` | — | 床层温度2 [degC] 0~320 / Bed temp 2 |
| `rBedTempHi` | `REAL` | 280.0 | 床层高限 [degC] 250~300 / Bed temp high |
| `rLoopFlow` | `REAL` | — | 循环气量 [Nm3/h] 0~200000 / Loop flow |
| `rLoopFlowMinPct` | `REAL` | 60.0 | 循环气下限百分比 [%] 40~80 / Loop flow min pct |
| `rDrumLevel` | `REAL` | — | 汽包液位 [%] 0~100 / Drum level |
| `rDrumPress` | `REAL` | — | 汽包压力 [MPa] 0~6 / Drum pressure |
| `rFreshCo` | `REAL` | — | 新鲜气 CO [%] 5~35 / Fresh CO |
| `rFreshH2` | `REAL` | — | 新鲜气 H2 [%] 40~80 / Fresh H2 |
| `rLoopRatio` | `REAL` | 4.0 | 循环比 [-] 2~8 / Loop ratio |
| `rHeatRate` | `REAL` | 20.0 | 升温速率 [degC/h] 5~40 / Heat rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_MethLoop` | — | 相位 [-] 枚举 / Phase |
| `rLoopRatioActual` | `REAL` | — | 实际循环比 [-] 0~10 / Actual loop ratio |
| `rDrumPressCmd` | `REAL` | — | 汽包压力指令 [MPa] 0~6 / Drum pressure cmd |
| `bRecycleCompRun` | `BOOL` | — | 循环机运行 [-] TRUE/FALSE / Recycle compressor |
| `bQuenchValveOpen` | `BOOL` | — | 冷激阀 [-] TRUE/FALSE / Quench valve |
| `bInterlockTrip` | `BOOL` | — | 联锁停车 [-] TRUE/FALSE / Interlock trip |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~27 / Fault code |
| `rHeatProgressPct` | `REAL` | — | 升温进度 [%] 0~100 / Heat progress |
| `tRunTime` | `TIME` | — | 运行时长 [s] 0~86400 / Run time |

## 调用示例

```iecst
FB_DL_MethanolSynthesisLoopSeq_0(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, rBedTemp1 := 1.0, rBedTemp2 := 1.0, rBedTempHi := 1.0, rLoopFlow := 1.0, rLoopFlowMinPct := 1.0, rDrumLevel := 1.0, rDrumPress := 1.0, rFreshCo := 1.0, rFreshH2 := 1.0, rLoopRatio := 1.0, rHeatRate := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStop` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
