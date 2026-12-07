# FB_DL_MethanolCrudeFlashSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rLevel` | `REAL` | — | 闪蒸槽液位 [%] 0~100 / Flash drum level |
| `rLevelHi` | `REAL` | 85.0 | 液位高限 [%] 70~95 / Level high |
| `rPress` | `REAL` | — | 闪蒸压力 [MPa] 0~1 / Flash pressure |
| `rPressSet` | `REAL` | 0.4 | 压力设定 [MPa] 0.2~0.8 / Pressure set |
| `rTemp` | `REAL` | — | 闪蒸温度 [degC] 0~90 / Flash temp |
| `bLevelFbHi` | `BOOL` | — | 高液位开关 [-] TRUE/FALSE / Level switch high |
| `bLevelFbLo` | `BOOL` | — | 低液位开关 [-] TRUE/FALSE / Level switch low |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_CrudeFlash` | — | 相位 [-] 枚举 / Phase |
| `rFlashValveCmdPct` | `REAL` | — | 闪蒸阀指令 [%] 0~100 / Flash valve cmd |
| `bGasRouteOpen` | `BOOL` | — | 闪蒸气外送 [-] TRUE/FALSE / Gas route open |
| `bDrainValveOpen` | `BOOL` | — | 排液阀 [-] TRUE/FALSE / Drain valve |
| `rFlashGasFlow` | `REAL` | — | 闪蒸气量 [Nm3/h] 0~20000 / Flash gas flow |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_MethanolCrudeFlashSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rLevel := 1.0, rLevelHi := 1.0, rPress := 1.0, rPressSet := 1.0, rTemp := 1.0, bLevelFbHi := TRUE, bLevelFbLo := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLevel` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
