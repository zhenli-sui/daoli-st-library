# FC_DL_ReturnSludgeRatioCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fQ` | `REAL` | — |  |
| `fMlss` | `REAL` | — |  |
| `fRss` | `REAL` | — |  |
| `fRMin` | `REAL` | — |  |
| `fRMax` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fR` | `REAL` | — |  |
| `fRPump` | `REAL` | — | 段 4｜派生量 |
| `fSolidLoad` | `REAL` | — | kg/h，除以池面积即得 kg/(m²·h) |
| `nTier` | `INT` | — |  |
| `bClamp` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fR_o : REAL, fRPump_o : REAL, fSolidLoad_o : REAL, nTier_o : INT, bClamp_o : BOOL, bOk_o : BOOL
r := FC_DL_ReturnSludgeRatioCalc(fQ := 1.0, fMlss := 1.0, fRss := 1.0, fRMin := 1.0, fRMax := 1.0, fR => fR_o, fRPump => fRPump_o, fSolidLoad => fSolidLoad_o, nTier => nTier_o, bClamp => bClamp_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fQ` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMlss` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRss` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
