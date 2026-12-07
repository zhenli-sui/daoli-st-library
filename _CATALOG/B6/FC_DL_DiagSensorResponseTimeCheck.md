# FC_DL_DiagSensorResponseTimeCheck

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60751（铂电阻温度计响应时间

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBefore` | `REAL` | — | 阶跃前稳定值 |
| `rAfter` | `REAL` | — | 阶跃后目标值（可用最终稳态） |
| `rV1` | `REAL` | — | 采样点 1 值 |
| `rT1` | `REAL` | — | 采样点 1 时刻 [s] |
| `rV2` | `REAL` | — | 采样点 2 值 |
| `rT2` | `REAL` | — | 采样点 2 时刻 [s] |
| `rT90LimitS` | `REAL` | — | T90 允许值 [s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTauS` | `REAL` | — | 时间常数 τ [s] |
| `rT63S` | `REAL` | — | T63 [s] |
| `rT90S` | `REAL` | — | T90 [s] |
| `bIdentifiable` | `BOOL` | — | TRUE = 两采样点都在过渡段，τ 可信 |
| `bOk` | `BOOL` | — | TRUE = T90 达标 |

## 调用示例

```iecst
// 输出需声明同名变量：rTauS_o : REAL, rT63S_o : REAL, rT90S_o : REAL, bIdentifiable_o : BOOL, bOk_o : BOOL
r := FC_DL_DiagSensorResponseTimeCheck(rBefore := 1.0, rAfter := 1.0, rV1 := 1.0, rT1 := 1.0, rV2 := 1.0, rT2 := 1.0, rT90LimitS := 1.0, rTauS => rTauS_o, rT63S => rT63S_o, rT90S => rT90S_o, bIdentifiable => bIdentifiable_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rBefore` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAfter` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rV1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rT1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
