# FC_DL_CementClinkerSiloBlendCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSiloAT` | `REAL` | — | A 库存量 t / Silo A stock |
| `fSiloAC3s` | `REAL` | — | A 库 C3S % / Silo A C3S |
| `fSiloBT` | `REAL` | — | B 库存量 t / Silo B stock |
| `fSiloBC3s` | `REAL` | — | B 库 C3S % / Silo B C3S |
| `fTargetC3s` | `REAL` | — | 目标 C3S % / Target C3S |
| `fDemandTph` | `REAL` | — | 总喂料 t/h / Total feed rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fRatioA` | `REAL` | — | A 库配比 0~1 / Ratio of silo A |
| `fBlendC3s` | `REAL` | — | 合成 C3S % / Blended C3S |
| `fRunHours` | `REAL` | — | 可支撑运行小时 h / Runnable hours |
| `bFeasible` | `BOOL` | — | 配比可解且物料够用 / Feasible |
| `iBlendClass` | `INT` | — | 1 仅A 2 混合 3 仅B / Blend class |

## 调用示例

```iecst
// 输出需声明同名变量：fRatioA_o : REAL, fBlendC3s_o : REAL, fRunHours_o : REAL, bFeasible_o : BOOL, iBlendClass_o : INT
r := FC_DL_CementClinkerSiloBlendCalc(fSiloAT := 1.0, fSiloAC3s := 1.0, fSiloBT := 1.0, fSiloBC3s := 1.0, fTargetC3s := 1.0, fDemandTph := 1.0, fRatioA => fRatioA_o, fBlendC3s => fBlendC3s_o, fRunHours => fRunHours_o, bFeasible => bFeasible_o, iBlendClass => iBlendClass_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fSiloAT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSiloAC3s` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSiloBT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSiloBC3s` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
