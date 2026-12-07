# FC_DL_TimeWrapFrameDiff

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nNew` | `DINT` | — | 本次计数（按有符号解析的 32 位值） / |
| `nOld` | `DINT` | — | 上次计数 / |
| `rDtS` | `REAL` | — | 两次采样间隔（s） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDiff` | `REAL` | — | 模 2^32 差值（计数） / |
| `bWrapped` | `BOOL` | — | 是否发生回绕 / |
| `rRateHz` | `REAL` | — | 计数速率（Hz） / |
| `bBackward` | `BOOL` | — | 出现倒退（非回绕） / |

## 调用示例

```iecst
// 输出需声明同名变量：rDiff_o : REAL, bWrapped_o : BOOL, rRateHz_o : REAL, bBackward_o : BOOL
r := FC_DL_TimeWrapFrameDiff(nNew := 1, nOld := 1, rDtS := 1.0, rDiff => rDiff_o, bWrapped => bWrapped_o, rRateHz => rRateHz_o, bBackward => bBackward_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nNew` 边界 | -2147483648 / -1 / 0 / 1 / 2147483647 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOld` 边界 | -2147483648 / -1 / 0 / 1 / 2147483647 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDtS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
