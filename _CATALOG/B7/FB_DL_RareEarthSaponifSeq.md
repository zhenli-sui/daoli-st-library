# FB_DL_RareEarthSaponifSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rSaponifSet` | `REAL` | 33.0 | 皂化率设定 [%] 30~36 / Saponification setpoint |
| `rOrgVolume` | `REAL` | 5.0 | 有机相体积 [L] 0.5~20 / Organic volume |
| `rAlkaliConc` | `REAL` | 6.0 | 碱液浓度 [mol/L] 1~12 / Alkali concentration |
| `rTempPv` | `REAL` | — | 温度实测 [degC] 20~60 / Temperature measured |
| `rTempHi` | `REAL` | 45.0 | 温度高限 [degC] 40~55 / Temperature high limit |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Saponif` | — | 运行相位 [-] 枚举 / Phase |
| `rSaponifRate` | `REAL` | — | 皂化率 [%] 0~100 / Saponification rate |
| `rAlkaliDose_lph` | `REAL` | — | 加碱流量 [L/h] 0~200 / Alkali dosing rate |
| `bHeaterOn` | `BOOL` | — | 加热器 [-] TRUE/FALSE / Heater |
| `bCirculatorOn` | `BOOL` | — | 循环泵 [-] TRUE/FALSE / Circulator |
| `bComplete` | `BOOL` | — | 批次完成 [-] TRUE/FALSE / Batch complete |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_RareEarthSaponifSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rSaponifSet := 1.0, rOrgVolume := 1.0, rAlkaliConc := 1.0, rTempPv := 1.0, rTempHi := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSaponifSet` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
