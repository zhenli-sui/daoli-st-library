# FC_DL_DiagFmeaCoverageAudit

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60812 FMEA 标准（RPN 与

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aRpn` | `ARRAY[0..9] OF REAL` | — | 各失效模式 RPN |
| `aCovered` | `ARRAY[0..9] OF BOOL` | — | 是否已有诊断/报警承接 |
| `rHighRpn` | `REAL` | — | 高危门限（典型 100） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCoveragePct` | `REAL` | — | 高危项覆盖率 [%] |
| `nHighCount` | `INT` | — | 高危项数目 |
| `nGapIdx` | `INT` | — | 最该补的项索引，-1 = 无缺口 |
| `nGapCount` | `INT` | — | 未覆盖的高危项数 |
| `nVerdict` | `INT` | — | 0 不可接受 ｜ 1 补缺口 ｜ 2 可接受 |

## 调用示例

```iecst
// 输出需声明同名变量：rCoveragePct_o : REAL, nHighCount_o : INT, nGapIdx_o : INT, nGapCount_o : INT, nVerdict_o : INT
r := FC_DL_DiagFmeaCoverageAudit(aRpn := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aCovered := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], rHighRpn := 1.0, rCoveragePct => rCoveragePct_o, nHighCount => nHighCount_o, nGapIdx => nGapIdx_o, nGapCount => nGapCount_o, nVerdict => nVerdict_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aRpn` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aCovered` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rHighRpn` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
