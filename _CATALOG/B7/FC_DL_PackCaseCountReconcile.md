# FC_DL_PackCaseCountReconcile

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 18354 第 5 章（计数与交接）、ISA-95 物流作业计量

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBottleCnt` | `INT` | — |  |
| `nPerCase` | `INT` | — |  |
| `nCaseCnt` | `INT` | — |  |
| `nPerPallet` | `INT` | — |  |
| `nPalletCnt` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nExpect` | `INT` | — |  |
| `nDiff` | `INT` | — |  |
| `bMatch` | `BOOL` | — |  |
| `bTailOk` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nExpect_o : INT, nDiff_o : INT, bMatch_o : BOOL, bTailOk_o : BOOL, bOk_o : BOOL
r := FC_DL_PackCaseCountReconcile(nBottleCnt := 1, nPerCase := 1, nCaseCnt := 1, nPerPallet := 1, nPalletCnt := 1, nExpect => nExpect_o, nDiff => nDiff_o, bMatch => bMatch_o, bTailOk => bTailOk_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBottleCnt` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPerCase` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCaseCnt` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPerPallet` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
