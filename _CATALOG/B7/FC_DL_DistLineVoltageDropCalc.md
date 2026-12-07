# FC_DL_DistLineVoltageDropCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 50052 供配电系统设计规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVnomV` | `REAL` | — | 额定电压 [V]（三相取线电压） |
| `rLoadA` | `REAL` | — | 负载电流 [A] |
| `rCosPhi` | `REAL` | — | 功率因数 0~1 |
| `rROhm` | `REAL` | — | 线路总电阻 [Ohm] |
| `rXOhm` | `REAL` | — | 线路总电抗 [Ohm] |
| `rLimitPct` | `REAL` | — | 允许压降 [%] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDropV` | `REAL` | — | 电压降 [V] |
| `rDropPct` | `REAL` | — | 电压降 [%] |
| `rVendV` | `REAL` | — | 末端电压 [V] |
| `bOk` | `BOOL` | — | TRUE = 压降在允许范围内 |

## 调用示例

```iecst
// 输出需声明同名变量：rDropV_o : REAL, rDropPct_o : REAL, rVendV_o : REAL, bOk_o : BOOL
r := FC_DL_DistLineVoltageDropCalc(rVnomV := 1.0, rLoadA := 1.0, rCosPhi := 1.0, rROhm := 1.0, rXOhm := 1.0, rLimitPct := 1.0, rDropV => rDropV_o, rDropPct => rDropPct_o, rVendV => rVendV_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVnomV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCosPhi` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rROhm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
