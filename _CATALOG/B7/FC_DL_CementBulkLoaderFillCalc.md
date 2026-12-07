# FC_DL_CementBulkLoaderFillCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fTruckCapT` | `REAL` | — | 车辆额定载重 t / Truck rated capacity |
| `fLoadedT` | `REAL` | — | 已装量 t / Loaded mass |
| `fLoadRateTph` | `REAL` | — | 装车速率 t/h / Loading rate |
| `fSiloLevelPct` | `REAL` | — | 库位 % / Silo level |
| `fSiloCapT` | `REAL` | — | 库容 t / Silo capacity |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFillPct` | `REAL` | — | 装载率 % / Fill ratio |
| `fRemainMin` | `REAL` | — | 剩余装车时间 min / Remaining loading time |
| `fTrucksAvail` | `REAL` | — | 库内可装车数 / Trucks available |
| `bOverload` | `BOOL` | — | 超装（>100%） / Overloaded |
| `bCanFinish` | `BOOL` | — | 可一车装满 / Can complete one truck |

## 调用示例

```iecst
// 输出需声明同名变量：fFillPct_o : REAL, fRemainMin_o : REAL, fTrucksAvail_o : REAL, bOverload_o : BOOL, bCanFinish_o : BOOL
r := FC_DL_CementBulkLoaderFillCalc(fTruckCapT := 1.0, fLoadedT := 1.0, fLoadRateTph := 1.0, fSiloLevelPct := 1.0, fSiloCapT := 1.0, fFillPct => fFillPct_o, fRemainMin => fRemainMin_o, fTrucksAvail => fTrucksAvail_o, bOverload => bOverload_o, bCanFinish => bCanFinish_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fTruckCapT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLoadedT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLoadRateTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSiloLevelPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
