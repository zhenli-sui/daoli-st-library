# FC_DL_HostlinkFrameFcsCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W342 第 3 章 HostLink 帧与 FCS

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `iFrameLen` | `INT` | — | 帧总长（含 CR） / frame length |
| `iUnit` | `INT` | — | 单元号 / unit number |
| `iFcsHi` | `INT` | — | FCS 高半字节 / FCS high nibble |
| `iFcsLo` | `INT` | — | FCS 低半字节 / FCS low nibble |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bFcsFmt` | `BOOL` | — | FCS 半字节均在 0~15 / nibble valid |
| `bUnitOk` | `BOOL` | — | 单元号 0~31 / unit ok |
| `bFrameOk` | `BOOL` | — | 长度与结束符位置合法 / frame ok |

## 调用示例

```iecst
// 输出需声明同名变量：bFcsFmt_o : BOOL, bUnitOk_o : BOOL, bFrameOk_o : BOOL
r := FC_DL_HostlinkFrameFcsCheck(iFrameLen := 1, iUnit := 1, iFcsHi := 1, iFcsLo := 1, bFcsFmt => bFcsFmt_o, bUnitOk => bUnitOk_o, bFrameOk => bFrameOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `iFrameLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iUnit` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iFcsHi` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iFcsLo` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
