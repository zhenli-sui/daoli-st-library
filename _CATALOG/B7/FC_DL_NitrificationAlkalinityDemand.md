# FC_DL_NitrificationAlkalinityDemand

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 50014 第 6.6 节、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fQ` | `REAL` | — |  |
| `fNh4In` | `REAL` | — |  |
| `fNh4Out` | `REAL` | — |  |
| `fNo3In` | `REAL` | — |  |
| `fNo3Out` | `REAL` | — |  |
| `fAlkIn` | `REAL` | — |  |
| `fAlkMin` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAlkCons` | `REAL` | — | 段 3｜当量折算（kg/h） |
| `fAlkRec` | `REAL` | — |  |
| `fAlkNet` | `REAL` | — |  |
| `fAlkOut` | `REAL` | — | 段 4｜出水碱度预测与缺口 |
| `fAlkGap` | `REAL` | — |  |
| `nTier` | `INT` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fAlkCons_o : REAL, fAlkRec_o : REAL, fAlkNet_o : REAL, fAlkOut_o : REAL, fAlkGap_o : REAL, nTier_o : INT, bOk_o : BOOL
r := FC_DL_NitrificationAlkalinityDemand(fQ := 1.0, fNh4In := 1.0, fNh4Out := 1.0, fNo3In := 1.0, fNo3Out := 1.0, fAlkIn := 1.0, fAlkMin := 1.0, fAlkCons => fAlkCons_o, fAlkRec => fAlkRec_o, fAlkNet => fAlkNet_o, fAlkOut => fAlkOut_o, fAlkGap => fAlkGap_o, nTier => nTier_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fQ` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNh4In` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNh4Out` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNo3In` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
