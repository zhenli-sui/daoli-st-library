# FC_DL_CeramicKilnHeatBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFuelNm3h` | `REAL` | — | 燃气流量（Nm³/h） / |
| `rLhv` | `REAL` | — | 燃气低位热值（kJ/Nm³） / |
| `rProdKgH` | `REAL` | — | 出窑制品量（kg/h） / |
| `rCpProd` | `REAL` | — | 制品比热（kJ/(kg·K)） / |
| `rTinC` | `REAL` | — | 入窑温度（°C） / |
| `rToutC` | `REAL` | — | 出窑温度（°C） / |
| `rWaterKgH` | `REAL` | — | 入窑水分（kg/h） / |
| `rFlueKgH` | `REAL` | — | 烟气量（kg/h） / |
| `rTflueC` | `REAL` | — | 烟气温度（°C） / |
| `rWallKw` | `REAL` | — | 窑体散热（kW） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rInKw` | `REAL` | — | 输入热功率（kW） / |
| `rUsefulKw` | `REAL` | — | 有效吸热（kW） / |
| `rFlueKw` | `REAL` | — | 烟气带走（kW） / |
| `rEffPct` | `REAL` | — | 热效率（%） / |
| `rUnaccPct` | `REAL` | — | 未计损失占输入（%） / |

## 调用示例

```iecst
// 输出需声明同名变量：rInKw_o : REAL, rUsefulKw_o : REAL, rFlueKw_o : REAL, rEffPct_o : REAL, rUnaccPct_o : REAL
r := FC_DL_CeramicKilnHeatBalance(rFuelNm3h := 1.0, rLhv := 1.0, rProdKgH := 1.0, rCpProd := 1.0, rTinC := 1.0, rToutC := 1.0, rWaterKgH := 1.0, rFlueKgH := 1.0, rTflueC := 1.0, rWallKw := 1.0, rInKw => rInKw_o, rUsefulKw => rUsefulKw_o, rFlueKw => rFlueKw_o, rEffPct => rEffPct_o, rUnaccPct => rUnaccPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rFuelNm3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLhv` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rProdKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCpProd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
