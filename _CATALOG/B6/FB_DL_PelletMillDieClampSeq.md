# FB_DL_PelletMillDieClampSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `bZeroSpeed` | `BOOL` | — | 主电机零速 [-] TRUE/FALSE / Zero speed |
| `bGateClosed` | `BOOL` | — | 进料闸门关 [-] TRUE/FALSE / Gate closed |
| `bDoorOpen` | `BOOL` | — | 安全门开 [-] TRUE/FALSE / Safety door open |
| `rClampPress` | `REAL` | — | 夹紧压力 [MPa] 0~20 / Clamp pressure |
| `rClampPressSet` | `REAL` | 14.0 | 夹紧设定 [MPa] 12~16 / Clamp set |
| `rLeakDropMax` | `REAL` | 0.5 | 允许压降 [MPa] 0.2~0.8 / Leak drop max |
| `bDieSeated` | `BOOL` | — | 新模就位 [-] TRUE/FALSE / Die seated |
| `tExchangeTimeout` | `TIME` | T#900S | 换模超时 [s] 600~1800 / Exchange timeout |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_DieClamp` | — | 相位 [-] 枚举 / Phase |
| `rClampPressPv` | `REAL` | — | 夹紧压力实测 [MPa] 0~20 / Clamp pressure pv |
| `bPumpCmd` | `BOOL` | — | 液压泵 [-] TRUE/FALSE / Pump cmd |
| `bClampOk` | `BOOL` | — | 夹紧到位 [-] TRUE/FALSE / Clamp ok |
| `bSafetyViolated` | `BOOL` | — | 安全条件丢失 [-] TRUE/FALSE / Safety violated |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_PelletMillDieClampSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, bZeroSpeed := TRUE, bGateClosed := TRUE, bDoorOpen := TRUE, rClampPress := 1.0, rClampPressSet := 1.0, rLeakDropMax := 1.0, bDieSeated := TRUE, tExchangeTimeout := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bZeroSpeed` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
