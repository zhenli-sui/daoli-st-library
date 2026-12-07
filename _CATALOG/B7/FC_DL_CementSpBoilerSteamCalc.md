# FC_DL_CementSpBoilerSteamCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fGasKgH` | `REAL` | — | 废气质量流量 kg/h / Exhaust gas mass flow |
| `fCpKjKgK` | `REAL` | — | 废气比热 kJ/(kg·K) / Gas specific heat |
| `fInletTempC` | `REAL` | — | 锅炉进口烟温 °C / Inlet gas temperature |
| `fOutletTempC` | `REAL` | — | 锅炉出口烟温 °C / Outlet gas temperature |
| `fSteamEnthalpy` | `REAL` | — | 蒸汽焓 kJ/kg / Steam enthalpy |
| `fFeedEnthalpy` | `REAL` | — | 给水焓 kJ/kg / Feedwater enthalpy |
| `fBlowdownPct` | `REAL` | — | 排污率 % / Blowdown ratio |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fHeatKjH` | `REAL` | — | 可回收热 kJ/h / Recoverable heat |
| `fPowerKw` | `REAL` | — | 折算热功率 kW / Equivalent thermal power |
| `fSteamKgH` | `REAL` | — | 产汽量 kg/h / Steam output |

## 调用示例

```iecst
// 输出需声明同名变量：fHeatKjH_o : REAL, fPowerKw_o : REAL, fSteamKgH_o : REAL
r := FC_DL_CementSpBoilerSteamCalc(fGasKgH := 1.0, fCpKjKgK := 1.0, fInletTempC := 1.0, fOutletTempC := 1.0, fSteamEnthalpy := 1.0, fFeedEnthalpy := 1.0, fBlowdownPct := 1.0, fHeatKjH => fHeatKjH_o, fPowerKw => fPowerKw_o, fSteamKgH => fSteamKgH_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fGasKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fCpKjKgK` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fInletTempC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fOutletTempC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
