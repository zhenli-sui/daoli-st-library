# FB_DL_PelletMillConditionerSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rFeedRate` | `REAL` | — | 粉料流量 [t/h] 0~40 / Feed rate |
| `rSteamPress` | `REAL` | — | 蒸汽压力 [MPa] 0~1 / Steam pressure |
| `rSteamPressMin` | `REAL` | 0.35 | 蒸汽压力下限 [MPa] 0.2~0.5 / Steam min |
| `rOutTemp` | `REAL` | — | 出料温度 [degC] 40~110 / Outlet temp |
| `rTempSet` | `REAL` | 90.0 | 温度设定 [degC] 80~100 / Temp set |
| `rMoisture` | `REAL` | — | 调质水分 [%] 10~25 / Moisture |
| `rMoistureSet` | `REAL` | 16.5 | 水分设定 [%] 15~18 / Moisture set |
| `rMoistureMax` | `REAL` | 18.0 | 水分上限 [%] 17~20 / Moisture max |
| `rSteamValveFb` | `REAL` | — | 蒸汽阀反馈 [%] 0~100 / Steam valve fb |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Conditioner` | — | 相位 [-] 枚举 / Phase |
| `rSteamValveCmd` | `REAL` | — | 蒸汽阀指令 [%] 0~100 / Steam valve cmd |
| `rWaterValveCmd` | `REAL` | — | 水阀指令 [%] 0~100 / Water valve cmd |
| `rSteamFlow` | `REAL` | — | 蒸汽流量 [kg/h] 0~6000 / Steam flow |
| `bTempInBand` | `BOOL` | — | 温度在带 [-] TRUE/FALSE / Temp in band |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |
| `rRetentionTime` | `REAL` | — | 调质时间 [s] 0~120 / Retention time |

## 调用示例

```iecst
FB_DL_PelletMillConditionerSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rFeedRate := 1.0, rSteamPress := 1.0, rSteamPressMin := 1.0, rOutTemp := 1.0, rTempSet := 1.0, rMoisture := 1.0, rMoistureSet := 1.0, rMoistureMax := 1.0, rSteamValveFb := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedRate` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
