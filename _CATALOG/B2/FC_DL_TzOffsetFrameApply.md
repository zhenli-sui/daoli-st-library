# FC_DL_TzOffsetFrameApply

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nUtcH` | `INT` | — | UTC 时 / |
| `nUtcM` | `INT` | — | UTC 分 / |
| `nUtcS` | `INT` | — | UTC 秒 / |
| `nQuarterOffset` | `INT` | — | 偏移（15 min 单位） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nLocalH` | `INT` | — | 本地时 / |
| `nLocalM` | `INT` | — | 本地分 / |
| `nLocalS` | `INT` | — | 本地秒 / |
| `nDayShift` | `INT` | — | 跨日：+1 次日 / -1 前日 / |
| `bValid` | `BOOL` | — | 输入是否合法 / |

## 调用示例

```iecst
// 输出需声明同名变量：nLocalH_o : INT, nLocalM_o : INT, nLocalS_o : INT, nDayShift_o : INT, bValid_o : BOOL
r := FC_DL_TzOffsetFrameApply(nUtcH := 1, nUtcM := 1, nUtcS := 1, nQuarterOffset := 1, nLocalH => nLocalH_o, nLocalM => nLocalM_o, nLocalS => nLocalS_o, nDayShift => nDayShift_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nUtcH` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nUtcM` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nUtcS` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nQuarterOffset` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
