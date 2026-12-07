# FC_DL_EnipCipIdentityStatusDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》表 5-1.2

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `wStatus` | `WORD` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bOwned` | `BOOL` | — |  |
| `bConfigured` | `BOOL` | — |  |
| `bMinorRecoverable` | `BOOL` | — |  |
| `bMinorUnrecoverable` | `BOOL` | — |  |
| `bMajorRecoverable` | `BOOL` | — |  |
| `bMajorUnrecoverable` | `BOOL` | — |  |
| `bDataTrustworthy` | `BOOL` | — |  |
| `nFaultClass` | `INT` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bOwned_o : BOOL, bConfigured_o : BOOL, bMinorRecoverable_o : BOOL, bMinorUnrecoverable_o : BOOL, bMajorRecoverable_o : BOOL, bMajorUnrecoverable_o : BOOL, bDataTrustworthy_o : BOOL, nFaultClass_o : INT
r := FC_DL_EnipCipIdentityStatusDecode(wStatus := 16#01, bOwned => bOwned_o, bConfigured => bConfigured_o, bMinorRecoverable => bMinorRecoverable_o, bMinorUnrecoverable => bMinorUnrecoverable_o, bMajorRecoverable => bMajorRecoverable_o, bMajorUnrecoverable => bMajorUnrecoverable_o, bDataTrustworthy => bDataTrustworthy_o, nFaultClass => nFaultClass_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `wStatus` 边界 | 16#0000 / 16#8000 / 16#FFFF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
