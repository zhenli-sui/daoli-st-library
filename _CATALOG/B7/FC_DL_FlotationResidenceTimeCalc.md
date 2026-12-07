# FC_DL_FlotationResidenceTimeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCellVolM3` | `REAL` | — | 单槽有效容积 m³ / Cell effective volume |
| `nCellCount` | `INT` | — | 串联槽数 / Number of cells |
| `fPulpFlowM3h` | `REAL` | — | 矿浆流量 m³/h / Pulp flow rate |
| `fAirFactor` | `REAL` | — | 充气系数（≥1） / Aeration volume factor |
| `fTimeMinRequired` | `REAL` | — | 该作业要求停留时间 min / Required residence time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fTotalVolM3` | `REAL` | — | 总有效容积 m³ / Total effective volume |
| `fResidenceMin` | `REAL` | — | 实际停留时间 min / Actual residence time |
| `bShortTime` | `BOOL` | — | 停留时间不足 / Residence too short |

## 调用示例

```iecst
// 输出需声明同名变量：fTotalVolM3_o : REAL, fResidenceMin_o : REAL, bShortTime_o : BOOL
r := FC_DL_FlotationResidenceTimeCalc(fCellVolM3 := 1.0, nCellCount := 1, fPulpFlowM3h := 1.0, fAirFactor := 1.0, fTimeMinRequired := 1.0, fTotalVolM3 => fTotalVolM3_o, fResidenceMin => fResidenceMin_o, bShortTime => bShortTime_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fCellVolM3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCellCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fPulpFlowM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fAirFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
