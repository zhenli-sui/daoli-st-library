# FB_DL_PelletMillCoolerSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rInTemp` | `REAL` | — | 进料温度 [degC] 40~110 / Inlet temp |
| `rOutTemp` | `REAL` | — | 出料温度 [degC] 20~90 / Outlet temp |
| `rAmbTemp` | `REAL` | — | 环境温度 [degC] 0~45 / Ambient temp |
| `rOutTempBand` | `REAL` | 5.0 | 出料温差带 [degC] 2~10 / Outlet band |
| `rLevel` | `REAL` | — | 料位 [%] 0~100 / Level |
| `rMoisture` | `REAL` | — | 水分 [%] 8~20 / Moisture |
| `bFanFb` | `BOOL` | — | 风机反馈 [-] TRUE/FALSE / Fan fb |
| `rStopTime` | `REAL` | 600.0 | 停留时间 [s] 300~900 / Stop time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Cooler` | — | 相位 [-] 枚举 / Phase |
| `rDischargeRateCmd` | `REAL` | — | 排料速度 [%/min] 0~100 / Discharge rate |
| `rCoolAirFlowCmd` | `REAL` | — | 冷却风量 [%] 0~100 / Cool air flow |
| `bFanCmd` | `BOOL` | — | 风机指令 [-] TRUE/FALSE / Fan cmd |
| `bTempOk` | `BOOL` | — | 温差合格 [-] TRUE/FALSE / Temp ok |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |
| `tBatchElapsed` | `TIME` | — | 批次历时 [s] 0~1800 / Batch elapsed |

## 调用示例

```iecst
FB_DL_PelletMillCoolerSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInTemp := 1.0, rOutTemp := 1.0, rAmbTemp := 1.0, rOutTempBand := 1.0, rLevel := 1.0, rMoisture := 1.0, bFanFb := TRUE, rStopTime := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rInTemp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
