# FC_DL_HydrocycloneFeedPressureCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fKqFactor` | `REAL` | — | 流量系数 Kq / Flow coefficient |
| `fTargetFlowM3h` | `REAL` | — | 目标流量 m³/h / Target flow |
| `fMeasPressKpa` | `REAL` | — | 实测给矿压力 kPa / Measured pressure |
| `fPumpMarginKpa` | `REAL` | — | 泵可用余量 kPa / Available pump margin |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPressNeedKpa` | `REAL` | — | 所需给矿压力 kPa / Required pressure |
| `fKqEst` | `REAL` | — | 反算流量系数 / Estimated Kq |
| `bNoMargin` | `BOOL` | — | 泵余量不足 / Insufficient margin |
| `bNozzleWorn` | `BOOL` | — | 嘴子磨损（Kq_est 偏大 15%） / Nozzle worn |

## 调用示例

```iecst
// 输出需声明同名变量：fPressNeedKpa_o : REAL, fKqEst_o : REAL, bNoMargin_o : BOOL, bNozzleWorn_o : BOOL
r := FC_DL_HydrocycloneFeedPressureCalc(fKqFactor := 1.0, fTargetFlowM3h := 1.0, fMeasPressKpa := 1.0, fPumpMarginKpa := 1.0, fPressNeedKpa => fPressNeedKpa_o, fKqEst => fKqEst_o, bNoMargin => bNoMargin_o, bNozzleWorn => bNozzleWorn_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fKqFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTargetFlowM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMeasPressKpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fPumpMarginKpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
