# FC_DL_UdsFrameMultiFrameSeq

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nFrameIndex` | `INT` | — | 连续帧序号（1 起） / Consecutive frame index |
| `nTotalLen` | `INT` | — | 报文总字节数 / Total payload bytes |
| `nBlockSize` | `INT` | — | 块大小 BS（0 不限） / Block size |
| `nStMinMs` | `INT` | — | 最小间隔 STmin ms / Separation time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSeqNo` | `INT` | — | 本帧序号 1~15 / Sequence number |
| `nFrameCount` | `INT` | — | 总帧数（含首帧） / Total frame count |
| `nFcNeeded` | `INT` | — | 需流控帧次数 / Flow control count |
| `bSnWrap` | `BOOL` | — | 本帧序号回绕到 1 / Sequence wrapped |
| `bLenExceed` | `BOOL` | — | 超单次传输上限（4095） / Length over limit |

## 调用示例

```iecst
// 输出需声明同名变量：nSeqNo_o : INT, nFrameCount_o : INT, nFcNeeded_o : INT, bSnWrap_o : BOOL, bLenExceed_o : BOOL
r := FC_DL_UdsFrameMultiFrameSeq(nFrameIndex := 1, nTotalLen := 1, nBlockSize := 1, nStMinMs := 1, nSeqNo => nSeqNo_o, nFrameCount => nFrameCount_o, nFcNeeded => nFcNeeded_o, bSnWrap => bSnWrap_o, bLenExceed => bLenExceed_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nFrameIndex` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nTotalLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nBlockSize` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nStMinMs` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
