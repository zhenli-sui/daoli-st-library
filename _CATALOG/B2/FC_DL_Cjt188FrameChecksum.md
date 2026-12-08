# FC_DL_Cjt188FrameChecksum

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 帧校验和（累加和取模 256）定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bySumPrev` | `BYTE` | — | 前段累加 |
| `byDataSum` | `BYTE` | — | 本段累加 |
| `byRx` | `BYTE` | — | 收到校验 |
| `byRxPrev` | `BYTE` | — | 上帧校验 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byCalc` | `BYTE` | — | 计算校验 |
| `bMatch` | `BOOL` | — | 一致 |
| `bSameAsPrev` | `BOOL` | — | 疑似重复 |

## 调用示例

```iecst
// 输出需声明同名变量：byCalc_o : BYTE, bMatch_o : BOOL, bSameAsPrev_o : BOOL
r := FC_DL_Cjt188FrameChecksum(bySumPrev := 16#01, byDataSum := 16#01, byRx := 16#01, byRxPrev := 16#01, byCalc => byCalc_o, bMatch => bMatch_o, bSameAsPrev => bSameAsPrev_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bySumPrev` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byDataSum` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byRx` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byRxPrev` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
