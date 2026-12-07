# FC_DL_ModbusCommEventLogParse

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Modbus 应用协议规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aPdu` | `ARRAY[0..63] OF BYTE` | — |  |
| `nLen` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 段 4｜自洽判定：ByteCount 必须等于 6（头内固定字段）+ 事件个数 |
| `nEventCount` | `INT` | — |  |
| `nMsgCount` | `INT` | — |  |
| `nLogCnt` | `INT` | — |  |
| `nRecvCnt` | `INT` | — |  |
| `nSentCnt` | `INT` | — |  |
| `nExcCnt` | `INT` | — |  |
| `nListenOnly` | `INT` | — |  |
| `nAddrErr` | `INT` | — |  |
| `nBusyErr` | `INT` | — |  |
| `bTruncated` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, nEventCount_o : INT, nMsgCount_o : INT, nLogCnt_o : INT, nRecvCnt_o : INT, nSentCnt_o : INT, nExcCnt_o : INT, nListenOnly_o : INT, nAddrErr_o : INT, nBusyErr_o : INT, bTruncated_o : BOOL
r := FC_DL_ModbusCommEventLogParse(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, bValid => bValid_o, nEventCount => nEventCount_o, nMsgCount => nMsgCount_o, nLogCnt => nLogCnt_o, nRecvCnt => nRecvCnt_o, nSentCnt => nSentCnt_o, nExcCnt => nExcCnt_o, nListenOnly => nListenOnly_o, nAddrErr => nAddrErr_o, nBusyErr => nBusyErr_o, bTruncated => bTruncated_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aPdu` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
