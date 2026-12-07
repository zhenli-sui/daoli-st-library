# FC_DL_PlasticExtrudMeltPressureDrop

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <挤出机换网器使用手册> 第 2 节压差-流量关系 与 <SPI 挤出指南> 第 5 节

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDpMpa` | `REAL` | — | 实测压差 [MPa] |
| `rDpCleanMpa` | `REAL` | — | 新网基准压差 [MPa] |
| `rFlowKgH` | `REAL` | — | 当前产量 [kg/h] |
| `rRefFlowKgH` | `REAL` | — | 基准产量 [kg/h] |
| `rDpRateMpaH` | `REAL` | — | 压差上升速率 [MPa/h] |
| `rLimitMpa` | `REAL` | — | 换网压差上限 [MPa] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rIndex` | `REAL` | — | 归一化堵塞度（1.0 洁净） |
| `rLeftH` | `REAL` | — | 剩余小时，-1 不可外推 |
| `bDueOut` | `BOOL` | — | TRUE = 已到换网压差上限 |

## 调用示例

```iecst
// 输出需声明同名变量：rIndex_o : REAL, rLeftH_o : REAL, bDueOut_o : BOOL
r := FC_DL_PlasticExtrudMeltPressureDrop(rDpMpa := 1.0, rDpCleanMpa := 1.0, rFlowKgH := 1.0, rRefFlowKgH := 1.0, rDpRateMpaH := 1.0, rLimitMpa := 1.0, rIndex => rIndex_o, rLeftH => rLeftH_o, bDueOut => bDueOut_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rDpMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDpCleanMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFlowKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRefFlowKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
