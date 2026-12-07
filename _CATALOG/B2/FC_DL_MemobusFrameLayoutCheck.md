# FC_DL_MemobusFrameLayoutCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MEMOBUS/Modbus 协议手册第 4 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bySlave` | `BYTE` | — | 从站地址 / slave address |
| `byFunc` | `BYTE` | — | 功能码 / function code |
| `iQty` | `INT` | — | 寄存器数/点数 / quantity |
| `iFrameLen` | `INT` | — | 实际帧长 / frame length |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `iRspLen` | `INT` | — | 期望应答字节数 / expected response len |
| `bBroadcast` | `BOOL` | — | 是否广播 / broadcast |
| `bLayoutOk` | `BOOL` | — | 长度为 8/9+2n 且 CRC 位存在 / layout ok |

## 调用示例

```iecst
// 输出需声明同名变量：iRspLen_o : INT, bBroadcast_o : BOOL, bLayoutOk_o : BOOL
r := FC_DL_MemobusFrameLayoutCheck(bySlave := 16#01, byFunc := 16#01, iQty := 1, iFrameLen := 1, iRspLen => iRspLen_o, bBroadcast => bBroadcast_o, bLayoutOk => bLayoutOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bySlave` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byFunc` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iQty` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iFrameLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
