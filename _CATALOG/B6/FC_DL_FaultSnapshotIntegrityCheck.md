# FC_DL_FaultSnapshotIntegrityCheck

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（快照数据一致性要求）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aValue` | `ARRAY[0..7] OF REAL` | — | 快照 8 通道 |
| `nExpect` | `INT` | — | 应有通道数 |
| `rLo` | `REAL` | — | 量程下限 |
| `rHi` | `REAL` | — | 量程上限 |
| `dwTsPrev` | `DWORD` | — | 上一帧时间戳 [ms] |
| `dwTsNow` | `DWORD` | — | 本帧时间戳 [ms] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nValidCh` | `INT` | — | 有效通道数 |
| `rCompletenessPct` | `REAL` | — | 完整度 [%] |
| `nIssueMask` | `INT` | — | 问题位图，见头注 |
| `nTrustLevel` | `INT` | — | 0~3 可信等级 |

## 调用示例

```iecst
// 输出需声明同名变量：nValidCh_o : INT, rCompletenessPct_o : REAL, nIssueMask_o : INT, nTrustLevel_o : INT
r := FC_DL_FaultSnapshotIntegrityCheck(aValue := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nExpect := 1, rLo := 1.0, rHi := 1.0, dwTsPrev := 16#01, dwTsNow := 16#01, nValidCh => nValidCh_o, rCompletenessPct => rCompletenessPct_o, nIssueMask => nIssueMask_o, nTrustLevel => nTrustLevel_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aValue` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nExpect` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLo` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rHi` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
