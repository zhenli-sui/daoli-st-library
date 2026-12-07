# FC_DL_FinsFrameHeaderBuild

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W227 第 4 章 FINS 帧格式

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byIcf` | `BYTE` | — | ICF 帧控制 / ICF |
| `byGct` | `BYTE` | — | GCT 网关计数 / GCT |
| `byRna` | `BYTE` | — | RNA 目标网络 / RNA |
| `byDa2` | `BYTE` | — | DA2 目标节点 / DA2 |
| `bySa1` | `BYTE` | — | SA1 源网络 / SA1 |
| `bySid` | `BYTE` | — | SID 服务标识 / SID |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `iLen` | `INT` | — | 头长度（恒 10） / header length |
| `bIsCmd` | `BOOL` | — | 是否命令帧 / command frame |
| `bNeedRsp` | `BOOL` | — | 是否要求应答 / response required |
| `bValidHdr` | `BOOL` | — | 保留位与 SID 合法 / header valid |

## 调用示例

```iecst
// 输出需声明同名变量：iLen_o : INT, bIsCmd_o : BOOL, bNeedRsp_o : BOOL, bValidHdr_o : BOOL
r := FC_DL_FinsFrameHeaderBuild(byIcf := 16#01, byGct := 16#01, byRna := 16#01, byDa2 := 16#01, bySa1 := 16#01, bySid := 16#01, iLen => iLen_o, bIsCmd => bIsCmd_o, bNeedRsp => bNeedRsp_o, bValidHdr => bValidHdr_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byIcf` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byGct` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byRna` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byDa2` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
