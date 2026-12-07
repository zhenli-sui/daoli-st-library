# FC_DL_EnipCipConnMgrAttrDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》表 5-6.1

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nOpen` | `INT` | — |  |
| `nAll` | `INT` | — |  |
| `nReject` | `INT` | — |  |
| `nMaxConn` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rUsage` | `REAL` | — | 段 2｜占用率 |
| `rRejectPct` | `REAL` | — |  |
| `bNearFull` | `BOOL` | — |  |
| `bParamSuspect` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rUsage_o : REAL, rRejectPct_o : REAL, bNearFull_o : BOOL, bParamSuspect_o : BOOL, bValid_o : BOOL
r := FC_DL_EnipCipConnMgrAttrDecode(nOpen := 1, nAll := 1, nReject := 1, nMaxConn := 1, rUsage => rUsage_o, rRejectPct => rRejectPct_o, bNearFull => bNearFull_o, bParamSuspect => bParamSuspect_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nOpen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nAll` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nReject` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nMaxConn` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
