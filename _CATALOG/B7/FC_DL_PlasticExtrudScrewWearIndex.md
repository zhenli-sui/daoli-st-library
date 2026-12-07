# FC_DL_PlasticExtrudScrewWearIndex

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <单螺杆挤出机维护手册> 第 6 节螺杆间隙与漏流 与 <塑料机械能效测试方法> 第 4 章比能耗

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOutKgH` | `REAL` | — | 产量 [kg/h] |
| `rScrewRpm` | `REAL` | — | 螺杆转速 [r/min] |
| `rPowerKw` | `REAL` | — | 主机功率 [kW] |
| `rRefKgHPerRpm` | `REAL` | — | 新机比产量 [(kg/h)/(r/min)] |
| `rRefKwhPerKg` | `REAL` | — | 新机比能耗 [kWh/kg] |
| `rWearLimit` | `REAL` | — | 报废阈值 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bReplace` | `BOOL` | — | TRUE = 已达报废阈值 |
| `rQDropPct` | `REAL` | — | 比产量跌幅 [%] |
| `rERisePct` | `REAL` | — | 比能耗涨幅 [%] |

## 调用示例

```iecst
// 输出需声明同名变量：bReplace_o : BOOL, rQDropPct_o : REAL, rERisePct_o : REAL
r := FC_DL_PlasticExtrudScrewWearIndex(rOutKgH := 1.0, rScrewRpm := 1.0, rPowerKw := 1.0, rRefKgHPerRpm := 1.0, rRefKwhPerKg := 1.0, rWearLimit := 1.0, bReplace => bReplace_o, rQDropPct => rQDropPct_o, rERisePct => rERisePct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rOutKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rScrewRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPowerKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRefKgHPerRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
