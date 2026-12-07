# FC_DL_FinsCommandFrameClassify

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W227 第 5 章命令一览

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byMain` | `BYTE` | — | 主命令码 / main code |
| `bySub` | `BYTE` | — | 子命令码 / sub code |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `iClass` | `INT` | — | 0 未知 1 读 2 写 3 控制 4 状态 / class |
| `iMinData` | `INT` | — | 最小请求数据长度（字节） / min data |
| `bWrite` | `BOOL` | — | 是否写类 / write class |
| `bKnown` | `BOOL` | — | 是否已收录 / known |

## 调用示例

```iecst
// 输出需声明同名变量：iClass_o : INT, iMinData_o : INT, bWrite_o : BOOL, bKnown_o : BOOL
r := FC_DL_FinsCommandFrameClassify(byMain := 16#01, bySub := 16#01, iClass => iClass_o, iMinData => iMinData_o, bWrite => bWrite_o, bKnown => bKnown_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byMain` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bySub` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
