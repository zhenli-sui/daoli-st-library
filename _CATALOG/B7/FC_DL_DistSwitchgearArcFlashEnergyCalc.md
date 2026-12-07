# FC_DL_DistSwitchgearArcFlashEnergyCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1584-2002（弧闪入射能量

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFaultKa` | `REAL` | — | 弧闪短路电流（三相，bolted 的 0.85 倍经验值由调用方给）[kA] |
| `rGapMm` | `REAL` | — | 电极间隙 [mm]，低压柜典型 10~40 |
| `rDistMm` | `REAL` | — | 人体到电弧距离 [mm] |
| `rClearS` | `REAL` | — | 清故障时间（保护动作 + 断路器分闸）[s] |
| `bInBox` | `BOOL` | — | TRUE = 柜内（封闭） / FALSE = 开放 |
| `bGrounded` | `BOOL` | — | TRUE = 系统接地 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rEnergyCalCm2` | `REAL` | — | 入射能量 [cal/cm2] |
| `rBoundaryMm` | `REAL` | — | 弧闪边界 [mm] |
| `nPpeClass` | `INT` | — | 0/1/2/3/4 对应 NFPA 70E PPE 类别 |
| `bDanger` | `BOOL` | — | TRUE = 超过 1.2 cal/cm2，禁止裸手操作 |

## 调用示例

```iecst
// 输出需声明同名变量：rEnergyCalCm2_o : REAL, rBoundaryMm_o : REAL, nPpeClass_o : INT, bDanger_o : BOOL
r := FC_DL_DistSwitchgearArcFlashEnergyCalc(rFaultKa := 1.0, rGapMm := 1.0, rDistMm := 1.0, rClearS := 1.0, bInBox := TRUE, bGrounded := TRUE, rEnergyCalCm2 => rEnergyCalCm2_o, rBoundaryMm => rBoundaryMm_o, nPpeClass => nPpeClass_o, bDanger => bDanger_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rFaultKa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGapMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDistMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rClearS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
