# FC_DL_McDeviceCodeFrameDecode

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MELSEC MC 设备代码表

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byCode` | `BYTE` | — | 设备代码 / device code |
| `iNumber` | `INT` | — | 软元件号（十进制） / device number |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byAddrL` | `BYTE` | — | 地址低字节 / addr low |
| `byAddrM` | `BYTE` | — | 地址中字节 / addr mid |
| `byAddrH` | `BYTE` | — | 地址高字节 / addr high |
| `iMaxNum` | `INT` | — | 该设备最大编号 / max number |
| `bBitDev` | `BOOL` | — | 是否位设备 / bit device |
| `bInRange` | `BOOL` | — | 编号未越界 / in range |

## 调用示例

```iecst
// 输出需声明同名变量：byAddrL_o : BYTE, byAddrM_o : BYTE, byAddrH_o : BYTE, iMaxNum_o : INT, bBitDev_o : BOOL, bInRange_o : BOOL
r := FC_DL_McDeviceCodeFrameDecode(byCode := 16#01, iNumber := 1, byAddrL => byAddrL_o, byAddrM => byAddrM_o, byAddrH => byAddrH_o, iMaxNum => iMaxNum_o, bBitDev => bBitDev_o, bInRange => bInRange_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byCode` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iNumber` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
