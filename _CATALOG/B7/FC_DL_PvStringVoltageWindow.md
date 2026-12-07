# FC_DL_PvStringVoltageWindow

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSer` | `INT` | — |  |
| `fVocStc` | `REAL` | — |  |
| `fVmpStc` | `REAL` | — |  |
| `fBetaVocPct` | `REAL` | — |  |
| `fBetaVmpPct` | `REAL` | — |  |
| `fTminC` | `REAL` | — |  |
| `fTmaxC` | `REAL` | — |  |
| `fInvMaxV` | `REAL` | — |  |
| `fMpptMinV` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fVocCold` | `REAL` | — | 段 1｜低温开路：负温度系数使电压升高 |
| `fVmpHot` | `REAL` | — | 段 2｜高温工作点：电压跌落，必须仍在 MPPT 窗口内 |
| `bVocOk` | `BOOL` | — |  |
| `bVmpOk` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fVocCold_o : REAL, fVmpHot_o : REAL, bVocOk_o : BOOL, bVmpOk_o : BOOL, bOk_o : BOOL
r := FC_DL_PvStringVoltageWindow(nSer := 1, fVocStc := 1.0, fVmpStc := 1.0, fBetaVocPct := 1.0, fBetaVmpPct := 1.0, fTminC := 1.0, fTmaxC := 1.0, fInvMaxV := 1.0, fMpptMinV := 1.0, fVocCold => fVocCold_o, fVmpHot => fVmpHot_o, bVocOk => bVocOk_o, bVmpOk => bVmpOk_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nSer` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fVocStc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fVmpStc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBetaVocPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
