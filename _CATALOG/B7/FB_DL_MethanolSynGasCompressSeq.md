# FB_DL_MethanolSynGasCompressSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rOilPress` | `REAL` | — | 润滑油压 [MPa] 0~0.6 / Lube oil pressure |
| `rOilPressMin` | `REAL` | 0.15 | 油压下限 [MPa] 0.1~0.3 / Oil pressure min |
| `rDischPress` | `REAL` | — | 排气压力 [MPa] 0~10 / Discharge pressure |
| `rDischPressSet` | `REAL` | 6.5 | 排气压力目标 [MPa] 4~8 / Discharge set |
| `rDischTemp` | `REAL` | — | 排气温度 [degC] 0~150 / Discharge temp |
| `rDischTempMax` | `REAL` | 120.0 | 排气温度高限 [degC] 100~140 / Temp max |
| `rVib` | `REAL` | — | 振动速度 [mm/s] 0~15 / Vibration |
| `rSpeedPct` | `REAL` | — | 转速 [%] 0~110 / Speed |
| `rRampPctPerMin` | `REAL` | 10.0 | 升速率 [%/min] 1~30 / Ramp rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_SynGasComp` | — | 相位 [-] 枚举 / Phase |
| `rSpeedCmdPct` | `REAL` | — | 转速指令 [%] 0~105 / Speed command |
| `bAntiSurgeOpen` | `BOOL` | — | 防喘振阀 [-] TRUE/FALSE / Anti-surge open |
| `bTrip` | `BOOL` | — | 跳车 [-] TRUE/FALSE / Trip |
| `nTripCode` | `INT` | — | 跳车码 [-] 0~199 / Trip code |
| `rLoadRate` | `REAL` | — | 加载速率 [%/min] 0~30 / Load rate |
| `tStateElapsed` | `TIME` | — | 本相历时 [s] 0~7200 / State elapsed |

## 调用示例

```iecst
FB_DL_MethanolSynGasCompressSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rOilPress := 1.0, rOilPressMin := 1.0, rDischPress := 1.0, rDischPressSet := 1.0, rDischTemp := 1.0, rDischTempMax := 1.0, rVib := 1.0, rSpeedPct := 1.0, rRampPctPerMin := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rOilPress` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
