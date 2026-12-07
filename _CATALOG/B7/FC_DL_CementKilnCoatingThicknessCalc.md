# FC_DL_CementKilnCoatingThicknessCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fRefTempC` | `REAL` | — | 耐火砖热面温度 °C / Hot face temperature |
| `fShellTempC` | `REAL` | — | 筒体壳温 °C / Shell temperature |
| `fBrickThkMm` | `REAL` | — | 耐火砖剩余厚度 mm / Brick thickness |
| `fBrickLambda` | `REAL` | — | 砖导热系数 W/(m·K) / Brick conductivity |
| `fCoatLambda` | `REAL` | — | 窑皮导热系数 W/(m·K) / Coating conductivity |
| `fHeatFluxKwM2` | `REAL` | — | 筒体热流 kW/m² / Shell heat flux |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCoatThkMm` | `REAL` | — | 窑皮厚度 mm（负=砖残薄） / Coating thickness |
| `fThermalResist` | `REAL` | — | 窑皮热阻 m²·K/W / Coating thermal resistance |
| `bBrickWorn` | `BOOL` | — | 砖已残薄（热阻为负） / Brick worn through |
| `bCoatThin` | `BOOL` | — | 窑皮偏薄（<40 mm） / Coating thin |
| `bCoatThick` | `BOOL` | — | 窑皮过厚（>150 mm） / Coating thick |

## 调用示例

```iecst
// 输出需声明同名变量：fCoatThkMm_o : REAL, fThermalResist_o : REAL, bBrickWorn_o : BOOL, bCoatThin_o : BOOL, bCoatThick_o : BOOL
r := FC_DL_CementKilnCoatingThicknessCalc(fRefTempC := 1.0, fShellTempC := 1.0, fBrickThkMm := 1.0, fBrickLambda := 1.0, fCoatLambda := 1.0, fHeatFluxKwM2 := 1.0, fCoatThkMm => fCoatThkMm_o, fThermalResist => fThermalResist_o, bBrickWorn => bBrickWorn_o, bCoatThin => bCoatThin_o, bCoatThick => bCoatThick_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fRefTempC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fShellTempC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBrickThkMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBrickLambda` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
