# FC_DL_UnixTimeFrameToBcd

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nUnixSec` | `DINT` | — | Unix 时间戳（s） / |
| `nUtcOffsetH` | `INT` | — | 时区偏移（小时，整点区） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bcdHour` | `BYTE` | — | BCD 时 / |
| `bcdMin` | `BYTE` | — | BCD 分 / |
| `bcdSec` | `BYTE` | — | BCD 秒 / |
| `nSod` | `INT` | — | 日内秒（应用偏移后） / |

## 调用示例

```iecst
// 输出需声明同名变量：bcdHour_o : BYTE, bcdMin_o : BYTE, bcdSec_o : BYTE, nSod_o : INT
r := FC_DL_UnixTimeFrameToBcd(nUnixSec := 1, nUtcOffsetH := 1, bcdHour => bcdHour_o, bcdMin => bcdMin_o, bcdSec => bcdSec_o, nSod => nSod_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nUnixSec` 边界 | -2147483648 / -1 / 0 / 1 / 2147483647 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nUtcOffsetH` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
