# FC_DL_BacnetSegmentFrameReassemble

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ASHRAE 135 BACnet 协议 APDU 分段（SEG/MOR/Sequence Number）字段定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bSeg` | `BOOL` | — | 分段标志 |
| `bMore` | `BOOL` | — | 更多后续 |
| `nSeqNo` | `INT` | — | 本段序号 |
| `nExpectSeq` | `INT` | — | 期望序号 |
| `nGotCount` | `INT` | — | 已收段数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bComplete` | `BOOL` | — | 完成 |
| `nNextSeq` | `INT` | — | 下一期望序号 |
| `bSeqOk` | `BOOL` | — | 序号连续 |
| `nTotalHint` | `INT` | — | 已收段数 |

## 调用示例

```iecst
// 输出需声明同名变量：bComplete_o : BOOL, nNextSeq_o : INT, bSeqOk_o : BOOL, nTotalHint_o : INT
r := FC_DL_BacnetSegmentFrameReassemble(bSeg := TRUE, bMore := TRUE, nSeqNo := 1, nExpectSeq := 1, nGotCount := 1, bComplete => bComplete_o, nNextSeq => nNextSeq_o, bSeqOk => bSeqOk_o, nTotalHint => nTotalHint_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bSeg` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bMore` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSeqNo` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nExpectSeq` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
