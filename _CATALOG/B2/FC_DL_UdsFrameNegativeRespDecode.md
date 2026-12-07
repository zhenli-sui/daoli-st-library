# FC_DL_UdsFrameNegativeRespDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nNrc` | `INT` | — | 否定响应码 0~255 / Negative response code |
| `nAttempt` | `INT` | — | 已重试次数 / Retry attempt |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `iActionClass` | `INT` | — | 动作类 1重试 2延时 3解锁 4致命 5等待 / Action class |
| `nBackoffMs` | `INT` | — | 建议退避 ms / Backoff time |
| `bPending` | `BOOL` | — | 处于 PENDING（0x78） / Response pending |
| `bFatal` | `BOOL` | — | 不可恢复 / Fatal |

## 调用示例

```iecst
// 输出需声明同名变量：iActionClass_o : INT, nBackoffMs_o : INT, bPending_o : BOOL, bFatal_o : BOOL
r := FC_DL_UdsFrameNegativeRespDecode(nNrc := 1, nAttempt := 1, iActionClass => iActionClass_o, nBackoffMs => nBackoffMs_o, bPending => bPending_o, bFatal => bFatal_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nNrc` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nAttempt` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
