# FC_DL_S7CommPduFrameDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · S7 通信 PDU 头（10 字节）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byProto` | `BYTE` | — | 协议标识（应为 0x32） / protocol id |
| `byRosctr` | `BYTE` | — | ROSCTR / ROSCTR |
| `iParamLen` | `INT` | — | 参数长度 / param length |
| `iDataLen` | `INT` | — | 数据长度 / data length |
| `iTotalLen` | `INT` | — | TPKT 总长 / TPKT length |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bProtoOk` | `BOOL` | — | 协议标识与 ROSCTR 合法 / protocol ok |
| `bLenOk` | `BOOL` | — | 长度自洽 / length ok |
| `iDiff` | `INT` | — | 实际-需要 差值 / difference |

## 调用示例

```iecst
// 输出需声明同名变量：bProtoOk_o : BOOL, bLenOk_o : BOOL, iDiff_o : INT
r := FC_DL_S7CommPduFrameDecode(byProto := 16#01, byRosctr := 16#01, iParamLen := 1, iDataLen := 1, iTotalLen := 1, bProtoOk => bProtoOk_o, bLenOk => bLenOk_o, iDiff => iDiff_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byProto` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byRosctr` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iParamLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iDataLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
