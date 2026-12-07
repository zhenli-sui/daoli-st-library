# FC_DL_PtpOffsetDelayFrameCalc

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rT1Ms` | `REAL` | — | t1 主发（ms） / |
| `rT2Ms` | `REAL` | — | t2 从收（ms） / |
| `rT3Ms` | `REAL` | — | t3 从发（ms） / |
| `rT4Ms` | `REAL` | — | t4 主收（ms） / |
| `rOffLimMs` | `REAL` | — | 允许偏移（ms） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOffsetMs` | `REAL` | — | 从钟相对主钟偏移（ms） / |
| `rDelayMs` | `REAL` | — | 路径延迟（ms） / |
| `bSyncOk` | `BOOL` | — | 偏移在允许内 / |
| `rRoundTripMs` | `REAL` | — | 往返时延（ms） / |

## 调用示例

```iecst
// 输出需声明同名变量：rOffsetMs_o : REAL, rDelayMs_o : REAL, bSyncOk_o : BOOL, rRoundTripMs_o : REAL
r := FC_DL_PtpOffsetDelayFrameCalc(rT1Ms := 1.0, rT2Ms := 1.0, rT3Ms := 1.0, rT4Ms := 1.0, rOffLimMs := 1.0, rOffsetMs => rOffsetMs_o, rDelayMs => rDelayMs_o, bSyncOk => bSyncOk_o, rRoundTripMs => rRoundTripMs_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rT1Ms` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rT2Ms` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rT3Ms` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rT4Ms` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
