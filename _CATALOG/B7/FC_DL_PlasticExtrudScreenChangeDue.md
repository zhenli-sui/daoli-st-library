# FC_DL_PlasticExtrudScreenChangeDue

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <挤出机换网器操作规程> 第 3 节换网周期 与 <塑料制品工艺卡> 换网字段

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDpMpa` | `REAL` | — | 当前压差 [MPa] |
| `rDpLimitMpa` | `REAL` | — | 压差上限 [MPa] |
| `rMassKg` | `REAL` | — | 累计产量 [kg] |
| `rMassLimitKg` | `REAL` | — | 产量上限 [kg] |
| `rRunH` | `REAL` | — | 连续运行 [h] |
| `rRunLimitH` | `REAL` | — | 时长上限 [h] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nReason` | `INT` | — | 原因码位组合 |
| `rMarginPct` | `REAL` | — | 压差裕度 [%]（负=已超） |

## 调用示例

```iecst
// 输出需声明同名变量：nReason_o : INT, rMarginPct_o : REAL
r := FC_DL_PlasticExtrudScreenChangeDue(rDpMpa := 1.0, rDpLimitMpa := 1.0, rMassKg := 1.0, rMassLimitKg := 1.0, rRunH := 1.0, rRunLimitH := 1.0, nReason => nReason_o, rMarginPct => rMarginPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rDpMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDpLimitMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMassKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMassLimitKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
