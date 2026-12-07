# FC_DL_McFrameSubheaderCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MELSEC MC 3E 帧格式

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `wSub` | `WORD` | — | 副头 / subheader |
| `byNet` | `BYTE` | — | 网络号 / network |
| `byPc` | `BYTE` | — | PC 号 / PC number |
| `wModuleIo` | `WORD` | — | 请求目标模块 IO / module IO |
| `byStation` | `BYTE` | — | 目标站号 / station |
| `iReqLen` | `INT` | — | 请求数据长度字段 / request length |
| `iTotalLen` | `INT` | — | 实际总长 / total length |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bIs3E` | `BOOL` | — | 是否 3E 副头 / is 3E |
| `bToCpu` | `BOOL` | — | 目标为本机 CPU / to CPU |
| `bLenOk` | `BOOL` | — | 长度自洽 / length ok |

## 调用示例

```iecst
// 输出需声明同名变量：bIs3E_o : BOOL, bToCpu_o : BOOL, bLenOk_o : BOOL
r := FC_DL_McFrameSubheaderCheck(wSub := 16#01, byNet := 16#01, byPc := 16#01, wModuleIo := 16#01, byStation := 16#01, iReqLen := 1, iTotalLen := 1, bIs3E => bIs3E_o, bToCpu => bToCpu_o, bLenOk => bLenOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `wSub` 边界 | 16#0000 / 16#8000 / 16#FFFF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byNet` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byPc` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `wModuleIo` 边界 | 16#0000 / 16#8000 / 16#FFFF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
